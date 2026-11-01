import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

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
        final refCode = user['referralCode']?.toString() ?? '';

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_tokenKey, token);
        await prefs.setString(_userIdKey, partnerId);
        await prefs.setString(_userNameKey, name);
        await prefs.setString(_userEmailKey, email);
        await prefs.setString(_userRoleKey, role);
        await prefs.setString(_userRefCodeKey, refCode);
        await prefs.setBool(_isAuthKey, true);
        await prefs.setString('currentUser', name);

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

  /// Get current partner details
  static Future<Map<String, String>> getCurrentPartner() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return {
        'id': prefs.getString(_userIdKey) ?? '',
        'name': prefs.getString(_userNameKey) ?? 'Partner',
        'email': prefs.getString(_userEmailKey) ?? '',
        'role': prefs.getString(_userRoleKey) ?? 'partner',
        'referralCode': prefs.getString(_userRefCodeKey) ?? '',
      };
    } catch (_) {
      return {
        'id': '',
        'name': 'Partner',
        'email': '',
        'role': 'partner',
        'referralCode': '',
      };
    }
  }

  /// Logout partner and remove session
  static Future<void> logout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);
      await prefs.remove(_userIdKey);
      await prefs.remove(_userNameKey);
      await prefs.remove(_userEmailKey);
      await prefs.remove(_userRoleKey);
      await prefs.remove(_userRefCodeKey);
      await prefs.remove(_isAuthKey);
      await prefs.remove('currentUser');
    } catch (_) {}
  }
}
