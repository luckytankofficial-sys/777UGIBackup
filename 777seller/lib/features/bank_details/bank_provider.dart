import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/hive_cache.dart';
import '../auth/auth_provider.dart';

import 'dart:typed_data';

class BankDetailsState {
  final String accountNumber;
  final String confirmAccountNumber;
  final String ifscCode;
  final String accountHolderName;
  final String upiId;
  final File? upiQrFile;
  final Uint8List? upiQrBytes;
  final String? upiQrFileName;
  final String? upiQrUrl;

  final String bankName;
  final bool loading;
  final String? error;
  final bool isSaved;

  // Account Password Verification Guard
  final bool isPasswordVerified;

  BankDetailsState({
    this.accountNumber = '',
    this.confirmAccountNumber = '',
    this.ifscCode = '',
    this.accountHolderName = '',
    this.upiId = '',
    this.upiQrFile,
    this.upiQrBytes,
    this.upiQrFileName,
    this.upiQrUrl,
    this.bankName = '',
    this.loading = false,
    this.error,
    this.isSaved = false,
    this.isPasswordVerified = false,
  });

  BankDetailsState copyWith({
    String? accountNumber,
    String? confirmAccountNumber,
    String? ifscCode,
    String? accountHolderName,
    String? upiId,
    File? upiQrFile,
    Uint8List? upiQrBytes,
    String? upiQrFileName,
    String? upiQrUrl,
    String? bankName,
    bool? loading,
    String? error,
    bool? isSaved,
    bool? isPasswordVerified,
  }) {
    return BankDetailsState(
      accountNumber: accountNumber ?? this.accountNumber,
      confirmAccountNumber: confirmAccountNumber ?? this.confirmAccountNumber,
      ifscCode: ifscCode ?? this.ifscCode,
      accountHolderName: accountHolderName ?? this.accountHolderName,
      upiId: upiId ?? this.upiId,
      upiQrFile: upiQrFile ?? this.upiQrFile,
      upiQrBytes: upiQrBytes ?? this.upiQrBytes,
      upiQrFileName: upiQrFileName ?? this.upiQrFileName,
      upiQrUrl: upiQrUrl ?? this.upiQrUrl,
      bankName: bankName ?? this.bankName,
      loading: loading ?? this.loading,
      error: error, // Can clear by passing null
      isSaved: isSaved ?? this.isSaved,
      isPasswordVerified: isPasswordVerified ?? this.isPasswordVerified,
    );
  }
}

class BankDetailsNotifier extends StateNotifier<BankDetailsState> {
  final ApiClient _apiClient;
  final Ref _ref;

  BankDetailsNotifier(this._apiClient, this._ref) : super(BankDetailsState()) {
    // Listen to user changes (login / logout / account switch)
    _ref.listen(authProvider, (previous, next) {
      final prevUser = previous?.user;
      final nextUser = next.user;
      if (nextUser != null && nextUser.id.isNotEmpty) {
        if (prevUser?.id != nextUser.id) {
          // Clean reset for new user
          state = BankDetailsState();
          _loadCachedDetails(nextUser.id);
          fetchBankDetails();
        }
      } else {
        // User logged out
        state = BankDetailsState();
      }
    });

    final currentUser = _ref.read(authProvider).user;
    if (currentUser != null && currentUser.id.isNotEmpty) {
      _loadCachedDetails(currentUser.id);
      fetchBankDetails();
    }
  }

  void _loadCachedDetails([String? userId]) {
    try {
      final uid = userId ?? _ref.read(authProvider).user?.id;
      if (uid == null || uid.isEmpty) {
        state = BankDetailsState();
        return;
      }
      final cached = HiveCache.getCachedBankDetails(userId: uid);
      if (cached.isNotEmpty) {
        final accNum = (cached['accountNumber'] ?? '').toString();
        final upi = (cached['upiId'] ?? '').toString();
        final hasDetails = accNum.isNotEmpty || upi.isNotEmpty;
        state = state.copyWith(
          accountNumber: accNum,
          confirmAccountNumber: accNum,
          ifscCode: (cached['ifscCode'] ?? '').toString(),
          accountHolderName: (cached['accountHolderName'] ?? '').toString(),
          upiId: upi,
          bankName: (cached['bankName'] ?? '').toString(),
          upiQrUrl: cached['upiQrUrl']?.toString(),
          isSaved: hasDetails,
        );
      } else {
        state = BankDetailsState();
      }
    } catch (_) {}
  }

  // Fetch Existing Bank Details for Seller
  Future<void> fetchBankDetails() async {
    final uid = _ref.read(authProvider).user?.id;
    if (uid == null || uid.isEmpty) {
      state = BankDetailsState();
      return;
    }

    state = state.copyWith(loading: true, error: null);
    try {
      final response = await _apiClient.dio.get('/api/seller/payout-details');
      if (response.statusCode == 200) {
        final dynamic raw = response.data;
        final Map<String, dynamic> data = (raw is Map && raw['bankDetails'] is Map)
            ? Map<String, dynamic>.from(raw['bankDetails'])
            : (raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{});

        final accNum = (data['accountNumber'] ?? '').toString();
        final ifsc = (data['ifscCode'] ?? '').toString();
        final holder = (data['accountHolderName'] ?? '').toString();
        final upi = (data['upiId'] ?? '').toString();
        final bank = (data['bankName'] ?? '').toString();
        final upiQr = data['upiQrUrl']?.toString();

        final hasDetails = accNum.isNotEmpty || upi.isNotEmpty;

        state = state.copyWith(
          accountNumber: accNum,
          confirmAccountNumber: accNum,
          ifscCode: ifsc,
          accountHolderName: holder,
          upiId: upi,
          bankName: bank,
          upiQrUrl: upiQr,
          loading: false,
          isSaved: hasDetails,
        );

        if (hasDetails) {
          await HiveCache.cacheBankDetails({
            'accountNumber': accNum,
            'ifscCode': ifsc,
            'accountHolderName': holder,
            'upiId': upi,
            'bankName': bank,
            'upiQrUrl': upiQr,
          }, userId: uid);
        } else {
          // When account has no bank details, ensure user cache is completely clean
          await HiveCache.clearUserSession(uid);
        }
      } else {
        state = state.copyWith(loading: false);
      }
    } catch (e) {
      state = state.copyWith(loading: false);
    }
  }

  // Lookup Bank Name via IFSC (Razorpay Open API)
  Future<void> lookupIfsc(String ifsc) async {
    final cleanIfsc = ifsc.trim().toUpperCase();
    if (cleanIfsc.length != 11) return;

    try {
      final dio = Dio();
      final res = await dio.get('https://ifsc.razorpay.com/$cleanIfsc');
      if (res.statusCode == 200) {
        final bank = res.data['BANK'] as String? ?? 'Verified Bank';
        state = state.copyWith(bankName: bank);
      }
    } catch (e) {
      state = state.copyWith(bankName: 'Self-Declared Bank');
    }
  }

  // Verify the account password before changing payout details
  Future<bool> verifyModificationPassword(String password) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final response = await _apiClient.dio.post(
        '/api/auth/verify-password',
        data: {'password': password.trim()},
      );
      if (response.data['success'] == true) {
        state = state.copyWith(
          loading: false,
          isPasswordVerified: true,
        );
        return true;
      } else {
        state = state.copyWith(
          loading: false,
          error: response.data['error'] ?? 'Incorrect account password.',
        );
        return false;
      }
    } on DioException catch (e) {
      final msg = e.response?.data['error'] ?? 'Incorrect account password.';
      state = state.copyWith(loading: false, error: msg);
      return false;
    } catch (e) {
      state = state.copyWith(loading: false, error: 'Password verification failed.');
      return false;
    }
  }

  // Submit Bank/Payout Details
  Future<bool> saveBankDetails([String? password]) async {
    if (!state.isPasswordVerified) {
      state = state.copyWith(
        error: 'Account password verification is mandatory before updating bank details.',
      );
      return false;
    }

    state = state.copyWith(loading: true, error: null);
    try {
      final dataMap = {
        'accountNumber': state.accountNumber.trim(),
        'ifscCode': state.ifscCode.trim().toUpperCase(),
        'accountHolderName': state.accountHolderName.trim(),
        'upiId': state.upiId.trim(),
        if (password != null && password.trim().isNotEmpty) 'password': password.trim(),
      };

      final formData = FormData.fromMap(dataMap);
      if (state.upiQrBytes != null) {
        formData.files.add(
          MapEntry(
            'upiQr',
            MultipartFile.fromBytes(
              state.upiQrBytes!,
              filename: state.upiQrFileName ?? 'upi_qr.jpg',
            ),
          ),
        );
      } else if (state.upiQrFile != null) {
        formData.files.add(
          MapEntry(
            'upiQr',
            await MultipartFile.fromFile(
              state.upiQrFile!.path,
              filename: 'upi_qr.jpg',
            ),
          ),
        );
      }

      final response = await _apiClient.dio.post(
        '/api/seller/payout-details',
        data: formData,
      );

      if (response.statusCode == 200) {
        state = state.copyWith(
          loading: false,
          isSaved: true,
          isPasswordVerified: false, // Reset password guard after success
        );
        final uid = _ref.read(authProvider).user?.id;
        if (uid != null && uid.isNotEmpty) {
          await HiveCache.cacheBankDetails({
            'accountNumber': state.accountNumber.trim(),
            'ifscCode': state.ifscCode.trim(),
            'accountHolderName': state.accountHolderName.trim(),
            'upiId': state.upiId.trim(),
            'bankName': state.bankName.trim(),
          }, userId: uid);
        }
        fetchBankDetails();
        return true;
      } else {
        state = state.copyWith(
          loading: false,
          error: response.data['error'] ?? 'Failed to save payout details.',
        );
        return false;
      }
    } on DioException catch (e) {
      final msg =
          e.response?.data['error'] ?? 'Server error saving bank details.';
      state = state.copyWith(loading: false, error: msg);
      return false;
    } catch (e) {
      state = state.copyWith(
        loading: false,
        error: 'An unexpected error occurred.',
      );
      return false;
    }
  }

  void updateField({
    String? accountNumber,
    String? confirmAccountNumber,
    String? ifscCode,
    String? accountHolderName,
    String? upiId,
    File? upiQrFile,
    Uint8List? upiQrBytes,
    String? upiQrFileName,
  }) {
    state = state.copyWith(
      accountNumber: accountNumber,
      confirmAccountNumber: confirmAccountNumber,
      ifscCode: ifscCode,
      accountHolderName: accountHolderName,
      upiId: upiId,
      upiQrFile: upiQrFile,
      upiQrBytes: upiQrBytes,
      upiQrFileName: upiQrFileName,
      isSaved: false, // Reset saved status on modification
    );
  }

  void resetVerification() {
    state = state.copyWith(isPasswordVerified: false, error: null);
  }

  void reset() {
    state = BankDetailsState();
  }
}

final bankDetailsNotifierProvider =
    StateNotifierProvider<BankDetailsNotifier, BankDetailsState>((ref) {
      final client = ref.watch(apiClientProvider);
      return BankDetailsNotifier(client, ref);
    });
