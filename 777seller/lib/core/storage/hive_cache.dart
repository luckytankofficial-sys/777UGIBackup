import 'package:hive_flutter/hive_flutter.dart';

class HiveCache {
  static const String _settingsBoxName = 'settings_box';
  static const String _notificationsBoxName = 'notifications_box';

  static Future<void> initialize() async {
    await Hive.initFlutter();
    await Hive.openBox(_settingsBoxName);
    await Hive.openBox(_notificationsBoxName);
    // Purge any legacy un-scoped bank details from older app runs
    await clearLegacyCache();
  }

  static Box get settingsBox => Hive.box(_settingsBoxName);
  static Box get notificationsBox => Hive.box(_notificationsBoxName);

  static Future<void> clearLegacyCache() async {
    try {
      if (settingsBox.containsKey('cached_bank_details')) {
        await settingsBox.delete('cached_bank_details');
      }
    } catch (_) {}
  }

  static Future<void> cacheExchangeRate(double rate) async {
    await settingsBox.put('exchange_rate', rate);
  }

  static double getCachedExchangeRate(double fallback) {
    return settingsBox.get('exchange_rate', defaultValue: fallback);
  }

  static Future<void> cacheWallets(Map<String, String> wallets) async {
    await settingsBox.put('wallets', wallets);
  }

  static Map<String, String> getCachedWallets() {
    final dynamic val = settingsBox.get('wallets');
    if (val is Map) {
      return Map<String, String>.from(val);
    }
    return {};
  }

  /// Cache bank details strictly scoped to a specific user ID
  static Future<void> cacheBankDetails(Map<String, dynamic> bankDetails, {String? userId}) async {
    if (userId != null && userId.isNotEmpty) {
      await settingsBox.put('cached_bank_details_$userId', bankDetails);
    }
  }

  /// Retrieve cached bank details strictly for the specified user ID
  static Map<String, dynamic> getCachedBankDetails({String? userId}) {
    if (userId == null || userId.isEmpty) {
      return {};
    }
    final dynamic val = settingsBox.get('cached_bank_details_$userId');
    if (val is Map) {
      return Map<String, dynamic>.from(val);
    }
    return {};
  }

  /// Clears user-specific cached data and legacy data
  static Future<void> clearUserSession([String? userId]) async {
    try {
      if (userId != null && userId.isNotEmpty) {
        await settingsBox.delete('cached_bank_details_$userId');
      }
      await clearLegacyCache();
      await notificationsBox.clear();
    } catch (_) {}
  }

  static Future<void> clearAll() async {
    await settingsBox.clear();
    await notificationsBox.clear();
  }
}
