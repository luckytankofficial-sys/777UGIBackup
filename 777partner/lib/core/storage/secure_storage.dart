import "dart:convert";
import "package:flutter_secure_storage/flutter_secure_storage.dart";

class SecureStorage {
  static final SecureStorage _instance = SecureStorage._internal();
  factory SecureStorage() => _instance;
  SecureStorage._internal();

  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final Map<String, String?> _memCache = {};

  static const String _keyAccessToken = "partner_access_token";
  static const String _keyPartnerId = "partner_id";
  static const String _keyPartnerName = "partner_name";
  static const String _keyPartnerEmail = "partner_email";
  static const String _keyReferralCode = "partner_referral_code";
  static const String _keyHostOverride = "partner_host_override";
  static const String _keyLastReadNotif = "partner_last_read_notifications_ts";
  static const String _keyReadNotifIds = "partner_read_notifications_ids";

  Future<void> write(String key, String value) async {
    _memCache[key] = value;
    await _storage.write(key: key, value: value);
  }

  Future<String?> read(String key) async {
    if (_memCache.containsKey(key)) return _memCache[key];
    final v = await _storage.read(key: key);
    _memCache[key] = v;
    return v;
  }

  Future<String?> getLastReadNotificationsTimestamp() async {
    return read(_keyLastReadNotif);
  }

  Future<void> setLastReadNotificationsTimestamp(String timestamp) async {
    await write(_keyLastReadNotif, timestamp);
  }

  Future<List<String>> getReadNotificationIds() async {
    final raw = await read(_keyReadNotifIds);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) return decoded.map((e) => e.toString()).toList();
    } catch (_) {}
    return [];
  }

  Future<void> saveReadNotificationIds(List<String> ids) async {
    final trimmed = ids.length > 500 ? ids.sublist(ids.length - 500) : ids;
    await write(_keyReadNotifIds, jsonEncode(trimmed));
  }

  Future<void> saveSession({
    required String token,
    required String partnerId,
    required String name,
    required String email,
    required String referralCode,
  }) async {
    _memCache[_keyAccessToken] = token;
    _memCache[_keyPartnerId] = partnerId;
    _memCache[_keyPartnerName] = name;
    _memCache[_keyPartnerEmail] = email;
    _memCache[_keyReferralCode] = referralCode;

    await _storage.write(key: _keyAccessToken, value: token);
    await _storage.write(key: _keyPartnerId, value: partnerId);
    await _storage.write(key: _keyPartnerName, value: name);
    await _storage.write(key: _keyPartnerEmail, value: email);
    await _storage.write(key: _keyReferralCode, value: referralCode);
  }

  Future<String?> getAccessToken() async {
    if (_memCache.containsKey(_keyAccessToken)) return _memCache[_keyAccessToken];
    final v = await _storage.read(key: _keyAccessToken);
    _memCache[_keyAccessToken] = v;
    return v;
  }

  Future<String?> getPartnerId() async {
    if (_memCache.containsKey(_keyPartnerId)) return _memCache[_keyPartnerId];
    final v = await _storage.read(key: _keyPartnerId);
    _memCache[_keyPartnerId] = v;
    return v;
  }

  Future<String?> getPartnerName() async {
    if (_memCache.containsKey(_keyPartnerName)) return _memCache[_keyPartnerName];
    final v = await _storage.read(key: _keyPartnerName);
    _memCache[_keyPartnerName] = v;
    return v;
  }

  Future<String?> getPartnerEmail() async {
    if (_memCache.containsKey(_keyPartnerEmail)) return _memCache[_keyPartnerEmail];
    final v = await _storage.read(key: _keyPartnerEmail);
    _memCache[_keyPartnerEmail] = v;
    return v;
  }

  Future<String?> getReferralCode() async {
    if (_memCache.containsKey(_keyReferralCode)) return _memCache[_keyReferralCode];
    final v = await _storage.read(key: _keyReferralCode);
    _memCache[_keyReferralCode] = v;
    return v;
  }

  Future<String?> getHostOverride() async {
    if (_memCache.containsKey(_keyHostOverride)) return _memCache[_keyHostOverride];
    final v = await _storage.read(key: _keyHostOverride);
    _memCache[_keyHostOverride] = v;
    return v;
  }

  Future<void> setHostOverride(String host) async {
    _memCache[_keyHostOverride] = host;
    await _storage.write(key: _keyHostOverride, value: host);
  }

  Future<void> clearSession() async {
    _memCache.clear();
    await _storage.delete(key: _keyAccessToken);
    await _storage.delete(key: _keyPartnerId);
    await _storage.delete(key: _keyPartnerName);
    await _storage.delete(key: _keyPartnerEmail);
    await _storage.delete(key: _keyReferralCode);
  }

  Future<bool> hasActiveSession() async {
    final token = await getAccessToken();
    final partnerId = await getPartnerId();
    return token != null && token.isNotEmpty && partnerId != null && partnerId.isNotEmpty;
  }
}
