import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class WalletSyncService {
  static const String _syncKey = 'synced_admin_wallets_v3';
  static const String _settingsUrl = 'https://backend777.vercel.app/api/public/settings';

  static Map<String, String> _wallets = {
    'BEP20': '',
    'ERC20': '',
    'TRC20': '',
    'SOL': '',
  };

  static final ValueNotifier<Map<String, String>> walletsNotifier =
      ValueNotifier<Map<String, String>>(_wallets);

  static bool _isSyncing = false;
  static DateTime? _lastSyncedAt;

  static Map<String, String> get currentWallets => Map.unmodifiable(_wallets);
  static bool get isSyncing => _isSyncing;
  static DateTime? get lastSyncedAt => _lastSyncedAt;
  static int get activeWalletCount => _wallets.values.where((w) => w.trim().isNotEmpty).length;

  /// Initialize from local cache first, then immediately sync live from database
  static Future<Map<String, String>> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_syncKey);
      if (saved != null) {
        final decoded = jsonDecode(saved);
        if (decoded is Map) {
          _wallets = decoded.map((k, v) => MapEntry(k.toString(), v.toString().trim()));
          walletsNotifier.value = Map.unmodifiable(_wallets);
        }
      }
    } catch (e) {
      debugPrint('[WalletSyncService] Cache read error: $e');
    }

    // Await live database sync so fresh admin addresses are ready immediately
    await syncFromBackend();
    return _wallets;
  }

  /// Real-time sync of the 4 admin deposit wallets directly from live database
  static Future<bool> syncFromBackend() async {
    if (_isSyncing) return false;
    _isSyncing = true;
    try {
      final cacheBuster = DateTime.now().millisecondsSinceEpoch;
      final uri = Uri.parse('$_settingsUrl?_t=$cacheBuster');
      final res = await http.get(uri).timeout(const Duration(seconds: 10));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data is Map && data['wallets'] is Map) {
          final raw = Map<String, dynamic>.from(data['wallets']);
          final Map<String, String> normalized = {
            'BEP20': (raw['BEP20'] ?? raw['bep20'] ?? '').toString().trim(),
            'ERC20': (raw['ERC20'] ?? raw['erc20'] ?? '').toString().trim(),
            'TRC20': (raw['TRC20'] ?? raw['trc20'] ?? '').toString().trim(),
            'SOL': (raw['SOL'] ?? raw['sol'] ?? '').toString().trim(),
          };

          _wallets = normalized;
          _lastSyncedAt = DateTime.now();
          walletsNotifier.value = Map.unmodifiable(_wallets);

          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_syncKey, jsonEncode(normalized));
          debugPrint('[WalletSyncService] Synced live admin wallets: $normalized');
          _isSyncing = false;
          return true;
        }
      }
    } catch (e) {
      debugPrint('[WalletSyncService] Backend sync failed: $e');
    }
    _isSyncing = false;
    return false;
  }

  /// Returns configured merchant address for a given network ID
  static String getWalletForNetwork(String? networkId) {
    if (networkId == null) return '';
    final id = networkId.toLowerCase();
    if (id == 'bsc' || id.contains('binance')) {
      return _wallets['BEP20'] ?? '';
    } else if (id == 'ethereum' || id.contains('eth')) {
      return _wallets['ERC20'] ?? '';
    } else if (id == 'tron' || id.contains('trc')) {
      return _wallets['TRC20'] ?? '';
    } else if (id == 'solana' || id.contains('sol')) {
      return _wallets['SOL'] ?? '';
    }
    return '';
  }
}
