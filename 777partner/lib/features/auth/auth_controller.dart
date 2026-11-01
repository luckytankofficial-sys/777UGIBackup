import "package:dio/dio.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "../../core/network/api_client.dart";

class AuthState {
  final bool isLoading;
  final bool isAuthenticated;
  final bool isDeboarded;
  final String? deboardedMessage;
  final String? partnerId;
  final String? name;
  final String? email;
  final String? referralCode;
  final String? errorMessage;

  const AuthState({
    this.isLoading = false,
    this.isAuthenticated = false,
    this.isDeboarded = false,
    this.deboardedMessage,
    this.partnerId,
    this.name,
    this.email,
    this.referralCode,
    this.errorMessage,
  });

  AuthState copyWith({
    bool? isLoading,
    bool? isAuthenticated,
    bool? isDeboarded,
    String? deboardedMessage,
    String? partnerId,
    String? name,
    String? email,
    String? referralCode,
    String? errorMessage,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isDeboarded: isDeboarded ?? this.isDeboarded,
      deboardedMessage: deboardedMessage ?? this.deboardedMessage,
      partnerId: partnerId ?? this.partnerId,
      name: name ?? this.name,
      email: email ?? this.email,
      referralCode: referralCode ?? this.referralCode,
      errorMessage: errorMessage,
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    Future.microtask(() => checkActiveSession());
    return const AuthState();
  }

  Future<void> triggerDeboarded({String? message}) async {
    final storage = ref.read(secureStorageProvider);
    await storage.clearSession();
    state = AuthState(
      isLoading: false,
      isAuthenticated: false,
      isDeboarded: true,
      deboardedMessage: message ??
          "You have been deboarded from the system.\nPlease contact customer support for more assistance.",
    );
  }

  Future<void> checkActiveSession() async {
    final storage = ref.read(secureStorageProvider);
    final hasSession = await storage.hasActiveSession();
    if (!hasSession) return;

    final id = await storage.getPartnerId();
    final name = await storage.getPartnerName();
    final email = await storage.getPartnerEmail();
    final refCode = await storage.getReferralCode();

    // Immediately authenticate with cached credentials so the app opens instantly (0ms delay)
    state = state.copyWith(
      isAuthenticated: true,
      partnerId: id,
      name: name,
      email: email,
      referralCode: refCode,
    );

    // Verify session status with backend asynchronously in background to catch deboarded accounts
    if (id != null && id.isNotEmpty) {
      final dio = ref.read(dioProvider);
      dio.get("/partner/dashboard/$id").then((response) async {
        if (response.data["isDeboarded"] == true ||
            response.data["partner"]?["role"] == "deboarded") {
          await triggerDeboarded(
            message: response.data["message"]?.toString() ??
                "You have been deboarded from the system.\nPlease contact customer support for more assistance.",
          );
        }
      }).catchError((e) async {
        if (e is DioException &&
            e.response?.statusCode == 403 &&
            (e.response?.data?["isDeboarded"] == true ||
                e.response?.data?["error"]?.toString().toLowerCase().contains("deboard") == true)) {
          final msg = e.response?.data?["message"]?.toString() ??
              e.response?.data?["error"]?.toString() ??
              "You have been deboarded from the system.\nPlease contact customer support for more assistance.";
          await triggerDeboarded(message: msg);
        }
      });
    }
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(isLoading: true, errorMessage: null, isDeboarded: false);
    try {
      final dio = ref.read(dioProvider);
      final storage = ref.read(secureStorageProvider);

      final response = await dio.post(
        "/auth/login",
        data: {
          "email": email.trim(),
          "password": password.trim(),
        },
      );

      final data = response.data;
      if (data["isDeboarded"] == true) {
        await triggerDeboarded(
          message: data["message"]?.toString() ??
              data["error"]?.toString() ??
              "You have been deboarded from the system.\nPlease contact customer support for more assistance.",
        );
        return false;
      }

      if (data["success"] == true) {
        final user = data["user"];
        if (user["role"] == "deboarded") {
          await triggerDeboarded(
            message: "You have been deboarded from the system.\nPlease contact customer support for more assistance.",
          );
          return false;
        }

        final token = data["token"] ?? "";
        final partnerId = user["_id"]?.toString() ?? user["id"]?.toString() ?? "";
        final name = user["name"]?.toString() ?? "Partner";
        final userEmail = user["email"]?.toString() ?? email;
        final refCode = user["referralCode"]?.toString() ?? "AGENT001";

        await storage.saveSession(
          token: token,
          partnerId: partnerId,
          name: name,
          email: userEmail,
          referralCode: refCode,
        );

        state = state.copyWith(
          isLoading: false,
          isAuthenticated: true,
          isDeboarded: false,
          partnerId: partnerId,
          name: name,
          email: userEmail,
          referralCode: refCode,
        );
        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          errorMessage: data["error"] ?? "Login failed. Invalid credentials.",
        );
        return false;
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 403 &&
          (e.response?.data?["isDeboarded"] == true ||
              e.response?.data?["error"]?.toString().toLowerCase().contains("deboard") == true)) {
        final msg = e.response?.data?["message"]?.toString() ??
            e.response?.data?["error"]?.toString() ??
            "You have been deboarded from the system.\nPlease contact customer support for more assistance.";
        await triggerDeboarded(message: msg);
        return false;
      }

      String msg = "Unable to connect to server.";
      if (e.response?.data != null && e.response?.data["error"] != null) {
        msg = e.response?.data["error"].toString() ?? msg;
      }
      state = state.copyWith(isLoading: false, errorMessage: msg);
      return false;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<void> logout() async {
    final storage = ref.read(secureStorageProvider);
    await storage.clearSession();
    state = const AuthState();
  }
}

final authControllerProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);
