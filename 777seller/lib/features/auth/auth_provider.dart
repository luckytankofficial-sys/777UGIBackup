import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import '../../core/models/user_model.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/secure_storage.dart';
import '../../core/storage/hive_cache.dart';

// Access secure storage provider
final secureStorageProvider = Provider<SecureStorage>((ref) => SecureStorage());

// Access API client provider
final apiClientProvider = Provider<ApiClient>((ref) {
  final storage = ref.watch(secureStorageProvider);
  final client = ApiClient(secureStorage: storage);
  return client;
});

class AuthState {
  final UserModel? user;
  final String? token;
  final bool loading;
  final String? error;
  final String? phoneNumber;
  final bool isRegistered;
  final bool isInitialized;
  final bool isDeboarded;
  final String? deboardedMessage;

  AuthState({
    this.user,
    this.token,
    this.loading = false,
    this.error,
    this.phoneNumber,
    this.isRegistered = false,
    this.isInitialized = false,
    this.isDeboarded = false,
    this.deboardedMessage,
  });

  AuthState copyWith({
    UserModel? user,
    String? token,
    bool? loading,
    String? error,
    String? phoneNumber,
    bool? isRegistered,
    bool? isInitialized,
    bool? isDeboarded,
    String? deboardedMessage,
  }) {
    return AuthState(
      user: user ?? this.user,
      token: token ?? this.token,
      loading: loading ?? this.loading,
      error: error, // Can reset error by passing null
      phoneNumber: phoneNumber ?? this.phoneNumber,
      isRegistered: isRegistered ?? this.isRegistered,
      isInitialized: isInitialized ?? this.isInitialized,
      isDeboarded: isDeboarded ?? this.isDeboarded,
      deboardedMessage: deboardedMessage ?? this.deboardedMessage,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final ApiClient _apiClient;
  final SecureStorage _secureStorage;

  AuthNotifier(this._apiClient, this._secureStorage) : super(AuthState()) {
    _apiClient.onAuthFailure = logout;
    checkSession();
  }

  Future<void> triggerDeboarded({String? message}) async {
    await _secureStorage.clearTokens();
    state = AuthState(
      isInitialized: true,
      isRegistered: false,
      isDeboarded: true,
      deboardedMessage: message ??
          'You have been deboarded from the system.\nPlease contact customer support for more assistance.',
    );
  }

  Future<void> checkSession() async {
    state = state.copyWith(loading: true);
    try {
      final token = await _secureStorage.getAccessToken();
      final tempPhone = await _secureStorage.getTempPhone();
      if (token != null) {
        try {
          final response = await _apiClient.dio.get('/api/auth/me');
          if (response.data['isDeboarded'] == true ||
              response.data['user']?['role'] == 'deboarded') {
            await triggerDeboarded(
              message: response.data['message']?.toString() ??
                  'You have been deboarded from the system.\nPlease contact customer support for more assistance.',
            );
            return;
          }
          if (response.data['success'] == true && response.data['user'] != null) {
            final user = UserModel.fromJson(response.data['user']);
            state = AuthState(
              user: user,
              token: token,
              isRegistered: true,
              isInitialized: true,
              phoneNumber: tempPhone,
            );
            return;
          }
        } on DioException catch (e) {
          if (e.response?.statusCode == 403 &&
              (e.response?.data?['isDeboarded'] == true ||
                  e.response?.data?['error']?.toString().toLowerCase().contains('deboard') == true)) {
            final msg = e.response?.data?['message']?.toString() ??
                e.response?.data?['error']?.toString() ??
                'You have been deboarded from the system.\nPlease contact customer support for more assistance.';
            await triggerDeboarded(message: msg);
            return;
          }
        } catch (_) {
          // Stale session or network failure
        }
        await _secureStorage.clearTokens();
        state = AuthState(isInitialized: true, phoneNumber: tempPhone);
      } else {
        state = AuthState(isInitialized: true, phoneNumber: tempPhone);
      }
    } catch (e) {
      state = AuthState(isInitialized: true);
    }
  }



  // Step 3: Register new user
  Future<bool> register({
    required String name,
    required String phone,
    required String email,
    required String password,
    String? referralCode,
  }) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final dataMap = <String, dynamic>{
        'name': name,
        'phone': phone.trim(),
        'email': email.toLowerCase().trim(),
        'password': password,
        'role': 'seller',
      };
      if (referralCode != null && referralCode.trim().isNotEmpty) {
        dataMap['referralCode'] = referralCode.trim();
      }
      final response = await _apiClient.dio.post(
        '/api/auth/register',
        data: dataMap,
      );

      if (response.data['success'] == true) {
        final token = response.data['token'] as String;
        final user = UserModel.fromJson(response.data['user']);
        await _secureStorage.saveTokens(
          accessToken: token,
        );
        await _secureStorage.clearTempPhone();

        state = AuthState(
          user: user,
          token: token,
          isRegistered: true,
          isInitialized: true,
        );
        return true;
      } else {
        state = state.copyWith(
          loading: false,
          error: response.data['error'] ?? 'Registration failed.',
        );
        return false;
      }
    } on DioException catch (e) {
      final message =
          e.response?.data['error'] ?? 'Server error during registration.';
      state = state.copyWith(loading: false, error: message);
      return false;
    } catch (e) {
      state = state.copyWith(
        loading: false,
        error: 'An unexpected error occurred.',
      );
      return false;
    }
  }

  // Alternate standard Login (used internally after OTP verify or directly)
  Future<bool> login(String email, String password) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final response = await _apiClient.dio.post(
        '/api/auth/login',
        data: {'email': email.toLowerCase().trim(), 'password': password},
      );

      if (response.data['isDeboarded'] == true ||
          response.data['user']?['role'] == 'deboarded') {
        await triggerDeboarded(
          message: response.data['message']?.toString() ??
              response.data['error']?.toString() ??
              'You have been deboarded from the system.\nPlease contact customer support for more assistance.',
        );
        return false;
      }

      if (response.data['success'] == true) {
        final token = response.data['token'] as String;
        final user = UserModel.fromJson(response.data['user']);
        await _secureStorage.saveTokens(
          accessToken: token,
        );
        await _secureStorage.clearTempPhone();
        await HiveCache.clearLegacyCache();

        state = AuthState(
          user: user,
          token: token,
          isRegistered: true,
          isInitialized: true,
        );
        return true;
      } else {
        state = state.copyWith(
          loading: false,
          error: response.data['error'] ?? 'Login failed.',
        );
        return false;
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 403 &&
          (e.response?.data?['isDeboarded'] == true ||
              e.response?.data?['error']?.toString().toLowerCase().contains('deboard') == true)) {
        final msg = e.response?.data?['message']?.toString() ??
            e.response?.data?['error']?.toString() ??
            'You have been deboarded from the system.\nPlease contact customer support for more assistance.';
        await triggerDeboarded(message: msg);
        return false;
      }

      String message = "Invalid credentials.";
      if (e.response?.data != null && e.response?.data["error"] != null) {
        message = e.response?.data["error"].toString() ?? message;
      } else if (e.response?.statusCode == 404) {
        message = "No account found with this email.";
      } else if (e.response?.statusCode == 401) {
        message = "Incorrect password. Please try again.";
      }
      state = state.copyWith(loading: false, error: message);
      return false;
    } catch (e) {
      state = state.copyWith(loading: false, error: "Connection error: $e");
      return false;
    }
  }

  Future<bool> updateProfile({
    required String name,
    required String phone,
    required String email,
    String? password,
    String? currentPassword,
  }) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final payload = <String, dynamic>{
        'name': name.trim(),
        'phone': phone.trim(),
        'email': email.trim().toLowerCase(),
      };
      if (password != null && password.trim().isNotEmpty) {
        payload['password'] = password.trim();
        if (currentPassword != null && currentPassword.trim().isNotEmpty) {
          payload['currentPassword'] = currentPassword.trim();
        }
      }

      final response = await _apiClient.dio.put(
        '/api/auth/profile',
        data: payload,
      );

      if (response.data['success'] == true && response.data['user'] != null) {
        final updatedUser = UserModel.fromJson(response.data['user']);
        state = state.copyWith(
          loading: false,
          user: updatedUser,
        );
        return true;
      } else {
        state = state.copyWith(
          loading: false,
          error: response.data['error'] ?? 'Failed to update profile.',
        );
        return false;
      }
    } on DioException catch (e) {
      final message = e.response?.data != null && e.response?.data['error'] != null
          ? e.response?.data['error'].toString() ?? 'Server error'
          : (e.message ?? 'Network error');
      state = state.copyWith(loading: false, error: message);
      return false;
    } catch (e) {
      state = state.copyWith(loading: false, error: 'Unexpected error: $e');
      return false;
    }
  }

  Future<void> updateKycStatus(String status) async {
    if (state.user != null) {
      state = state.copyWith(user: state.user!.copyWith(kycStatus: status));
    }
  }

  Future<void> logout() async {
    final currentUserId = state.user?.id;
    await _secureStorage.clearTokens();
    await _secureStorage.clearTempPhone();
    await HiveCache.clearUserSession(currentUserId);
    state = AuthState(isInitialized: true);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final client = ref.watch(apiClientProvider);
  final storage = ref.watch(secureStorageProvider);
  return AuthNotifier(client, storage);
});
