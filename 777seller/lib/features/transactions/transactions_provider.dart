import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';
import '../auth/auth_provider.dart';
import '../notifications/notifications_provider.dart';

class TransactionModel {
  final String id;
  final String userId;
  final String txHash;
  final double amountUsdt;
  final String network;
  final double rateLockedInr;
  final String status; // pending, confirmed, verified, rejected
  final String createdAt;
  final PayoutModel? payout;

  TransactionModel({
    required this.id,
    required this.userId,
    required this.txHash,
    required this.amountUsdt,
    required this.network,
    required this.rateLockedInr,
    required this.status,
    required this.createdAt,
    this.payout,
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      txHash: json['txHash']?.toString() ?? '',
      amountUsdt: (json['amountUsdt'] as num?)?.toDouble() ?? 0.0,
      network: json['network'] as String? ?? 'Unknown',
      rateLockedInr: (json['rateLockedInr'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] as String? ?? 'pending',
      createdAt: json['createdAt'] as String? ?? DateTime.now().toIso8601String(),
      payout: json['payout'] != null && json['payout'] is Map<String, dynamic>
          ? PayoutModel.fromJson(json['payout'] as Map<String, dynamic>)
          : null,
    );
  }
}

class PayoutModel {
  final String id;
  final String? depositId;
  final String userId;
  final double amountInr;
  final String payoutMethod;
  final String status; // pending, paid, approved
  final String? paidAt;
  final String? payoutReference;
  final String? payoutScreenshot;

  PayoutModel({
    required this.id,
    this.depositId,
    required this.userId,
    required this.amountInr,
    required this.payoutMethod,
    required this.status,
    this.paidAt,
    this.payoutReference,
    this.payoutScreenshot,
  });

  factory PayoutModel.fromJson(Map<String, dynamic> json) {
    return PayoutModel(
      id: json['id']?.toString() ?? '',
      depositId: json['depositId']?.toString(),
      userId: json['userId']?.toString() ?? '',
      amountInr: (json['amountInr'] as num?)?.toDouble() ?? 0.0,
      payoutMethod: json['payoutMethod'] as String? ?? 'Bank',
      status: json['status'] as String? ?? 'pending',
      paidAt: json['paidAt'] as String?,
      payoutReference: json['payoutReference'] as String?,
      payoutScreenshot: json['payoutScreenshot'] as String?,
    );
  }
}

class TransactionsState {
  final List<TransactionModel> transactions;
  final double totalUsdtSold;
  final double totalInrReceived;
  final bool loading;
  final String? error;

  TransactionsState({
    this.transactions = const [],
    this.totalUsdtSold = 0.0,
    this.totalInrReceived = 0.0,
    this.loading = false,
    this.error,
  });

  TransactionsState copyWith({
    List<TransactionModel>? transactions,
    double? totalUsdtSold,
    double? totalInrReceived,
    bool? loading,
    String? error,
  }) {
    return TransactionsState(
      transactions: transactions ?? this.transactions,
      totalUsdtSold: totalUsdtSold ?? this.totalUsdtSold,
      totalInrReceived: totalInrReceived ?? this.totalInrReceived,
      loading: loading ?? this.loading,
      error: error,
    );
  }
}

class TransactionsNotifier extends StateNotifier<TransactionsState> {
  final ApiClient _apiClient;
  final Ref _ref;
  Timer? _periodicTimer;

  TransactionsNotifier(this._apiClient, this._ref)
    : super(TransactionsState()) {
    // Listen to auth status changes to reload automatically
    _ref.listen(authProvider, (previous, next) {
      if (next.user != null) {
        fetchDashboard();
        _startPeriodicPolling();
      } else {
        _periodicTimer?.cancel();
        state = TransactionsState();
      }
    });

    if (_ref.read(authProvider).user != null) {
      fetchDashboard();
      _startPeriodicPolling();
    }
  }

  void _startPeriodicPolling() {
    _periodicTimer?.cancel();
    _periodicTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (_ref.read(authProvider).user != null) {
        fetchDashboard(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _periodicTimer?.cancel();
    super.dispose();
  }

  Future<void> fetchDashboard({bool silent = false}) async {
    if (!silent) {
      state = state.copyWith(loading: true);
    }
    try {
      final response = await _apiClient.dio.get('/api/seller/dashboard');
      if (response.statusCode == 200 && response.data != null) {
        final rawTx = response.data['transactions'] as List? ?? [];
        final txList = rawTx
            .map((x) => TransactionModel.fromJson(x as Map<String, dynamic>))
            .toList();

        // Update KYC status locally to match server dashboard state
        final newKycStatus = response.data['kycStatus'] as String?;
        if (newKycStatus != null) {
          _ref.read(authProvider.notifier).updateKycStatus(newKycStatus);
        }

        // Calculate statistics
        // Total USDT Sold = sum of verified/confirmed/paid/approved deposits
        final totalUsdt = txList
            .where((tx) {
              final st = tx.status.toLowerCase().trim();
              return st == 'verified' ||
                  st == 'confirmed' ||
                  st == 'approved' ||
                  st == 'completed' ||
                  st == 'paid';
            })
            .fold(0.0, (sum, tx) => sum + tx.amountUsdt);

        // Total INR Received = sum of paid or approved payouts
        final totalInr = txList
            .where((tx) {
              final st = tx.status.toLowerCase().trim();
              final pst = (tx.payout?.status ?? '').toLowerCase().trim();
              return st == 'approved' ||
                  st == 'paid' ||
                  st == 'completed' ||
                  st == 'verified' ||
                  st == 'confirmed' ||
                  pst == 'approved' ||
                  pst == 'paid' ||
                  pst == 'completed';
            })
            .fold(0.0, (sum, tx) {
              final payoutAmount = tx.payout?.amountInr;
              if (payoutAmount != null && payoutAmount > 0) {
                return sum + payoutAmount;
              }
              final rate = tx.rateLockedInr > 0 ? tx.rateLockedInr : 90.0;
              return sum + (tx.amountUsdt * rate);
            });

        state = TransactionsState(
          transactions: txList,
          totalUsdtSold: totalUsdt,
          totalInrReceived: totalInr,
          loading: false,
        );

        // Synchronize notification feed and trigger in-app alerts if approved or rejected!
        _ref
            .read(notificationsNotifierProvider.notifier)
            .syncFromTransactions(txList);
      }
    } catch (e) {
      if (!silent) {
        state = state.copyWith(
          loading: false,
          error: 'Failed to load transaction history.',
        );
      }
    }
  }

  // Create new deposit trade
  Future<TransactionModel?> createDeposit({
    required double amountUsdt,
    required String network,
    required String txHash,
    String? payoutMode,
  }) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final dataMap = <String, dynamic>{
        'amountUsdt': amountUsdt,
        'network': network,
        'txHash': txHash.trim(),
      };
      if (payoutMode != null) {
        dataMap['payoutMode'] = payoutMode;
      }
      final response = await _apiClient.dio.post(
        '/api/seller/deposit',
        data: dataMap,
      );

      if (response.statusCode == 201 && response.data != null) {
        final newDep = TransactionModel.fromJson(response.data['deposit']);
        await fetchDashboard(); // Reload history & stats
        return newDep;
      }
    } on DioException catch (e) {
      final msg =
          e.response?.data['error'] ?? 'Failed to submit deposit trade.';
      state = state.copyWith(loading: false, error: msg);
    } catch (e) {
      state = state.copyWith(
        loading: false,
        error: 'An unexpected network error occurred.',
      );
    }
    return null;
  }
}

final transactionsNotifierProvider =
    StateNotifierProvider<TransactionsNotifier, TransactionsState>((ref) {
      final client = ref.watch(apiClientProvider);
      return TransactionsNotifier(client, ref);
    });
