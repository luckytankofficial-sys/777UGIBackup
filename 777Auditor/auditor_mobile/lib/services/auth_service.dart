import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'audit_history_service.dart';

class AuthResult {
  final bool success;
  final String message;
  final Map<String, dynamic>? user;

  const AuthResult({
    required this.success,
    required this.message,
    this.user,
  });

  factory AuthResult.success({String message = 'Success', Map<String, dynamic>? user}) {
    return AuthResult(success: true, message: message, user: user);
  }

  factory AuthResult.failure(String message) {
    return AuthResult(success: false, message: message);
  }
}

class AuthService {
  static const String _apiBaseUrl = 'https://backend777.vercel.app/api';
  static const String _tokenKey = 'partner_auth_token';
  static const String _userIdKey = 'partner_user_id';
  static const String _userNameKey = 'partner_user_name';
  static const String _userEmailKey = 'partner_user_email';
  static const String _userPhoneKey = 'partner_user_phone';
  static const String _userAgentCodeKey = 'partner_agent_code';
  static const String _userRoleKey = 'partner_user_role';
  static const String _userRefCodeKey = 'partner_ref_code';
  static const String _isAuthKey = 'partner_is_authenticated';

  /// Clear legacy mock accounts (Admin777, chainscan_users)
  static Future<void> cleanupLegacyMockData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.containsKey('chainscan_users')) {
        await prefs.remove('chainscan_users');
      }
      final token = prefs.getString(_tokenKey);
      if (token == null || token.isEmpty) {
        await prefs.remove('currentUser');
        await prefs.remove(_isAuthKey);
      }
    } catch (_) {}
  }

  /// Authenticate against 777 Database via backend /api/auth/login
  /// Only partners onboarded by Admin are permitted access.
  static Future<AuthResult> login(String identifier, String password) async {
    final cleanId = identifier.trim().toLowerCase();
    final cleanPass = password.trim();

    if (cleanId.isEmpty || cleanPass.isEmpty) {
      return AuthResult.failure('Please enter both Partner ID / Email and Password.');
    }

    try {
      final uri = Uri.parse('$_apiBaseUrl/auth/login');
      final response = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'identifier': cleanId,
              'email': cleanId,
              'username': cleanId,
              'password': cleanPass,
            }),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      // Check for deboarded status
      if (data['isDeboarded'] == true) {
        return AuthResult.failure(
          data['message']?.toString() ??
              data['error']?.toString() ??
              'Your partner account has been deboarded. Contact Admin.',
        );
      }

      if (response.statusCode == 200 && data['success'] == true) {
        final user = data['user'] as Map<String, dynamic>? ?? {};
        final role = (user['role'] ?? '').toString().toLowerCase();

        if (role == 'deboarded') {
          return AuthResult.failure(
            'Your partner account has been deboarded. Access restricted.',
          );
        }

        // STRICT ONBOARDED PARTNER CHECK
        if (role != 'partner' && role != 'admin') {
          return AuthResult.failure(
            'Access Denied: Only admin-onboarded Partners can access 777 Auditor. (Detected: $role)',
          );
        }

        final token = data['token']?.toString() ?? '';
        final partnerId = user['id']?.toString() ?? user['_id']?.toString() ?? '';
        final name = user['name']?.toString() ?? 'Partner';
        final email = user['email']?.toString() ?? cleanId;
        final phone = user['phone']?.toString() ?? user['mobile']?.toString() ?? '';
        final refCode = user['referralCode']?.toString() ?? user['referral_code']?.toString() ?? '';
        final agentCode = refCode.isNotEmpty
            ? refCode
            : (user['agentCode']?.toString() ??
                user['merchantCode']?.toString() ??
                (partnerId.length > 4 ? 'AGENT-${partnerId.substring(partnerId.length - 4).toUpperCase()}' : 'AGENT-001'));

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_tokenKey, token);
        await prefs.setString(_userIdKey, partnerId);
        await prefs.setString(_userNameKey, name);
        await prefs.setString(_userEmailKey, email);
        await prefs.setString(_userPhoneKey, phone);
        await prefs.setString(_userAgentCodeKey, agentCode);
        await prefs.setString(_userRoleKey, role);
        await prefs.setString(_userRefCodeKey, refCode);
        await prefs.setBool(_isAuthKey, true);
        await prefs.setString('currentUser', name);

        // Immediately load this specific agent's audit records
        await AuditHistoryService.getHistory();

        return AuthResult.success(
          message: 'Welcome $name',
          user: user,
        );
      } else {
        final errorMsg = data['error']?.toString() ??
            data['message']?.toString() ??
            'Invalid credentials. Please verify with Admin.';
        return AuthResult.failure(errorMsg);
      }
    } catch (e) {
      return AuthResult.failure(
        'Unable to reach 777 server. Please check your internet connection.',
      );
    }
  }

  /// Check whether an authenticated partner session exists
  static Future<bool> isLoggedIn() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isAuth = prefs.getBool(_isAuthKey) ?? false;
      final token = prefs.getString(_tokenKey);
      final email = prefs.getString(_userEmailKey);
      return isAuth && token != null && token.isNotEmpty && email != null && email.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Get current cached partner details
  static Future<Map<String, String>> getCurrentPartner() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final partnerId = prefs.getString(_userIdKey) ?? '';
      final refCode = prefs.getString(_userRefCodeKey) ?? '';
      final agentCode = prefs.getString(_userAgentCodeKey) ??
          (refCode.isNotEmpty
              ? refCode
              : (partnerId.length > 4 ? 'AGENT-${partnerId.substring(partnerId.length - 4).toUpperCase()}' : 'AGENT-001'));

      return {
        'id': partnerId,
        'name': prefs.getString(_userNameKey) ?? 'Partner',
        'email': prefs.getString(_userEmailKey) ?? '',
        'phone': prefs.getString(_userPhoneKey) ?? '',
        'agentCode': agentCode,
        'role': prefs.getString(_userRoleKey) ?? 'partner',
        'referralCode': refCode,
      };
    } catch (_) {
      return {
        'id': '',
        'name': 'Partner',
        'email': '',
        'phone': '',
        'agentCode': 'AGENT-001',
        'role': 'partner',
        'referralCode': '',
      };
    }
  }

  /// Sync fresh partner profile from backend to ensure agent code, phone, and name are 100% current
  static Future<Map<String, String>> syncCurrentPartnerProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final partnerId = prefs.getString(_userIdKey);
      final token = prefs.getString(_tokenKey);

      if (partnerId != null && partnerId.isNotEmpty) {
        final uri = Uri.parse('$_apiBaseUrl/partner/dashboard/$partnerId');
        final res = await http.get(uri, headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        }).timeout(const Duration(seconds: 8));

        if (res.statusCode == 200) {
          final data = jsonDecode(res.body);
          final partner = data['partner'] as Map<String, dynamic>? ?? {};

          final name = partner['name']?.toString() ?? prefs.getString(_userNameKey) ?? 'Partner';
          final email = partner['email']?.toString() ?? prefs.getString(_userEmailKey) ?? '';
          final phone = partner['phone']?.toString() ?? prefs.getString(_userPhoneKey) ?? '';
          final refCode = partner['referralCode']?.toString() ?? partner['referral_code']?.toString() ?? '';
          final agentCode = refCode.isNotEmpty
              ? refCode
              : (prefs.getString(_userAgentCodeKey) ??
                  (partnerId.length > 4 ? 'AGENT-${partnerId.substring(partnerId.length - 4).toUpperCase()}' : 'AGENT-001'));

          await prefs.setString(_userNameKey, name);
          await prefs.setString(_userEmailKey, email);
          await prefs.setString(_userPhoneKey, phone);
          await prefs.setString(_userAgentCodeKey, agentCode);
          await prefs.setString(_userRefCodeKey, refCode);

          return {
            'id': partnerId,
            'name': name,
            'email': email,
            'phone': phone,
            'agentCode': agentCode,
            'role': prefs.getString(_userRoleKey) ?? 'partner',
            'referralCode': refCode,
          };
        }
      }
    } catch (_) {}
    return getCurrentPartner();
  }

  /// Logout partner and remove session (wipes in-memory audit history so next agent never sees it)
  static Future<void> logout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);
      await prefs.remove(_userIdKey);
      await prefs.remove(_userNameKey);
      await prefs.remove(_userEmailKey);
      await prefs.remove(_userPhoneKey);
      await prefs.remove(_userAgentCodeKey);
      await prefs.remove(_userRoleKey);
      await prefs.remove(_userRefCodeKey);
      await prefs.remove(_isAuthKey);
      await prefs.remove('currentUser');

      // Clear in-memory history notifier immediately
      AuditHistoryService.historyNotifier.value = [];
    } catch (_) {}
  }
}
