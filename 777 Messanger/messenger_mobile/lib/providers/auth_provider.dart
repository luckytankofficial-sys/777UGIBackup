import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/env_config.dart';
import '../core/services/socket_service.dart';
import '../models/agent_model.dart';

class AuthState {
  final bool isLoading;
  final AgentModel? agent;
  final String? token;
  final String? errorMessage;
  final bool isDeboarded;

  const AuthState({
    this.isLoading = false,
    this.agent,
    this.token,
    this.errorMessage,
    this.isDeboarded = false,
  });

  bool get isAuthenticated => agent != null && token != null;

  AuthState copyWith({
    bool? isLoading,
    AgentModel? agent,
    String? token,
    String? errorMessage,
    bool? isDeboarded,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      agent: agent ?? this.agent,
      token: token ?? this.token,
      errorMessage: errorMessage,
      isDeboarded: isDeboarded ?? this.isDeboarded,
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  static const String _tokenKey = '777_messenger_jwt';
  static const String _agentKey = '777_messenger_agent';
  final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
  ));

  @override
  AuthState build() {
    Future.microtask(() => initAuth());
    return const AuthState();
  }

  Future<void> initAuth() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(_tokenKey);
      final agentRaw = prefs.getString(_agentKey);

      if (token != null && agentRaw != null) {
        final agentJson = jsonDecode(agentRaw) as Map<String, dynamic>;
        final agent = AgentModel.fromJson(agentJson);

        state = state.copyWith(agent: agent, token: token);
        // Connect realtime socket
        SocketService.instance.connect(agent.id, token);
      }
    } catch (e) {
      if (kDebugMode) print('[AuthNotifier] init error: $e');
    }
  }

  Future<bool> login(String identifier, String password) async {
    state = state.copyWith(isLoading: true, errorMessage: null, isDeboarded: false);

    try {
      final url = '${EnvConfig.apiBaseUrl}/messenger/auth/login';
      final response = await _dio.post(
        url,
        data: {
          'identifier': identifier.trim(),
          'password': password.trim(),
        },
      );

      final data = response.data;
      if (data['success'] == true) {
        final token = data['token'] as String;
        final partnerJson = data['partner'] as Map<String, dynamic>;
        final agent = AgentModel.fromJson(partnerJson);

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_tokenKey, token);
        await prefs.setString(_agentKey, jsonEncode(partnerJson));

        state = state.copyWith(
          isLoading: false,
          agent: agent,
          token: token,
          errorMessage: null,
          isDeboarded: false,
        );

        // Connect real-time socket
        SocketService.instance.connect(agent.id, token);
        return true;
      } else {
        final err = data['error']?.toString() ?? 'Login failed';
        final isDeboarded = data['isDeboarded'] == true;
        state = state.copyWith(isLoading: false, errorMessage: err, isDeboarded: isDeboarded);
        return false;
      }
    } on DioException catch (e) {
      String msg = 'Connection failed. Please check internet connection.';
      bool isDeboarded = false;
      if (e.response != null && e.response?.data != null) {
        final d = e.response!.data;
        if (d is Map) {
          msg = d['error']?.toString() ?? 'Invalid Partner Credentials';
          isDeboarded = d['isDeboarded'] == true;
        }
      }
      state = state.copyWith(isLoading: false, errorMessage: msg, isDeboarded: isDeboarded);
      return false;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<void> logout() async {
    SocketService.instance.disconnect();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_agentKey);

    state = const AuthState();
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);
