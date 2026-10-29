import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/hive_cache.dart';
import '../auth/auth_provider.dart';

class SettingsData {
  final double exchangeRate;
  final Map<String, String> wallets;
  final String hawalaChannel; // 'telegram', 'whatsapp', 'both'
  final String hawalaTelegramHandle;
  final String hawalaWhatsappNumber;
  final double hawalaMinLimit;
  final bool loading;
  final String? error;

  SettingsData({
    this.exchangeRate = 92.50,
    this.wallets = const {},
    this.hawalaChannel = 'telegram',
    this.hawalaTelegramHandle = 'G_777_hawala_desk',
    this.hawalaWhatsappNumber = '+919876543210',
    this.hawalaMinLimit = 2000.0,
    this.loading = false,
    this.error,
  });

  SettingsData copyWith({
    double? exchangeRate,
    Map<String, String>? wallets,
    String? hawalaChannel,
    String? hawalaTelegramHandle,
    String? hawalaWhatsappNumber,
    double? hawalaMinLimit,
    bool? loading,
    String? error,
  }) {
    return SettingsData(
      exchangeRate: exchangeRate ?? this.exchangeRate,
      wallets: wallets ?? this.wallets,
      hawalaChannel: hawalaChannel ?? this.hawalaChannel,
      hawalaTelegramHandle: hawalaTelegramHandle ?? this.hawalaTelegramHandle,
      hawalaWhatsappNumber: hawalaWhatsappNumber ?? this.hawalaWhatsappNumber,
      hawalaMinLimit: hawalaMinLimit ?? this.hawalaMinLimit,
      loading: loading ?? this.loading,
      error: error,
    );
  }
}

class SettingsNotifier extends StateNotifier<SettingsData> {
  final ApiClient _apiClient;
  Timer? _pollingTimer;

  SettingsNotifier(this._apiClient)
      : super(SettingsData(
          exchangeRate: HiveCache.getCachedExchangeRate(92.50),
          wallets: HiveCache.getCachedWallets(),
        )) {
    fetchSettings();
    startPolling();
  }

  void startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      fetchSettings(isPolling: true);
    });
  }

  Future<void> fetchSettings({bool isPolling = false}) async {
    if (!isPolling) {
      state = state.copyWith(loading: true);
    }
    try {
      final cacheBuster = DateTime.now().millisecondsSinceEpoch;
      final response = await _apiClient.dio.get('/api/public/settings?_t=$cacheBuster');
      debugPrint('[RateProvider] Got settings response: ${response.statusCode}, ${response.data}');
      if (response.statusCode == 200 && response.data != null) {
        final rate =
            (response.data['exchangeRate'] as num?)?.toDouble() ?? 92.50;
        final rawWallets = response.data['wallets'];
        Map<String, String> wallets = {};
        if (rawWallets is Map) {
          wallets = Map<String, String>.from(rawWallets);
        }
        final hawalaChannel = response.data['hawalaChannel'] as String? ?? 'telegram';
        final hawalaTg = response.data['hawalaTelegramHandle'] as String? ?? 'G_777_hawala_desk';
        final hawalaWa = response.data['hawalaWhatsappNumber'] as String? ?? '+919876543210';
        final hawalaMin = (response.data['hawalaMinLimit'] as num?)?.toDouble() ?? 2000.0;

        // Persist to local disk cache immediately
        HiveCache.cacheExchangeRate(rate);
        HiveCache.cacheWallets(wallets);

        state = SettingsData(
          exchangeRate: rate,
          wallets: wallets,
          hawalaChannel: hawalaChannel,
          hawalaTelegramHandle: hawalaTg,
          hawalaWhatsappNumber: hawalaWa,
          hawalaMinLimit: hawalaMin,
          loading: false,
        );
      }
    } catch (e) {
      debugPrint('[RateProvider] Error fetching settings: $e');
      if (!isPolling) {
        state = state.copyWith(
          loading: false,
          error: 'Failed to load rate settings.',
        );
      }
    }
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }
}

final settingsNotifierProvider =
    StateNotifierProvider<SettingsNotifier, SettingsData>((ref) {
      final client = ref.watch(apiClientProvider);
      return SettingsNotifier(client);
    });
