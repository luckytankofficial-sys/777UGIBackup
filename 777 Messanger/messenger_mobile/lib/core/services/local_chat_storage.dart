import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/message_model.dart';

class CallLogModel {
  final String id;
  final String remoteName;
  final String remoteReferralCode;
  final String remoteId;
  final String callType; // 'audio' or 'video'
  final bool isIncoming;
  final int durationSeconds;
  final String status; // 'Answered', 'Missed', 'Declined', 'Outgoing'
  final DateTime timestamp;

  CallLogModel({
    required this.id,
    required this.remoteName,
    required this.remoteReferralCode,
    required this.remoteId,
    required this.callType,
    required this.isIncoming,
    required this.durationSeconds,
    required this.status,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'remoteName': remoteName,
    'remoteReferralCode': remoteReferralCode,
    'remoteId': remoteId,
    'callType': callType,
    'isIncoming': isIncoming,
    'durationSeconds': durationSeconds,
    'status': status,
    'timestamp': timestamp.toIso8601String(),
  };

  factory CallLogModel.fromJson(Map<String, dynamic> json) {
    return CallLogModel(
      id: json['id']?.toString() ?? '',
      remoteName: json['remoteName']?.toString() ?? 'Partner',
      remoteReferralCode: json['remoteReferralCode']?.toString() ?? 'AGENT',
      remoteId: json['remoteId']?.toString() ?? '',
      callType: json['callType']?.toString() ?? 'video',
      isIncoming: json['isIncoming'] == true,
      durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
      status: json['status']?.toString() ?? 'Outgoing',
      timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

class LocalChatStorage {
  static const String _msgPrefix = '777_msgs_';
  static const String _convListKey = '777_local_conv_keys';
  static const String _callLogsKey = '777_recent_call_logs';

  /// Deterministically creates a conversation ID for two agents
  static String getDirectConvId(String idA, String idB) {
    final list = [idA.trim(), idB.trim()]..sort();
    return 'direct_${list[0]}__${list[1]}';
  }

  /// System Admin Desk conversation ID for a given partner
  static String getAdminDeskConvId(String partnerId) {
    return 'sys_admin_${partnerId.trim()}';
  }

  /// Settlement Desk conversation ID for a given partner
  static String getSettlementDeskConvId(String partnerId) {
    return 'sys_settlement_${partnerId.trim()}';
  }

  /// Load all local messages for a conversation
  static Future<List<MessageModel>> getMessages(String conversationId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_msgPrefix$conversationId');
      if (raw == null || raw.isEmpty) return [];

      final List decoded = jsonDecode(raw) as List;
      return decoded.map((item) => MessageModel.fromJson(Map<String, dynamic>.from(item))).toList();
    } catch (e) {
      if (kDebugMode) print('[LocalChatStorage] getMessages error: $e');
      return [];
    }
  }

  /// Save or update a message in local device storage
  static Future<void> saveMessage(MessageModel message) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_msgPrefix${message.conversationId}';
      final raw = prefs.getString(key);
      List<Map<String, dynamic>> list = [];

      if (raw != null && raw.isNotEmpty) {
        final List decoded = jsonDecode(raw) as List;
        list = decoded.map((e) => Map<String, dynamic>.from(e)).toList();
      }

      final existingIndex = list.indexWhere((m) => m['id'] == message.id);
      if (existingIndex >= 0) {
        list[existingIndex] = message.toJson();
      } else {
        list.add(message.toJson());
      }

      await prefs.setString(key, jsonEncode(list));

      // Track active conversation keys
      final existingKeys = prefs.getStringList(_convListKey) ?? [];
      if (!existingKeys.contains(message.conversationId)) {
        existingKeys.add(message.conversationId);
        await prefs.setStringList(_convListKey, existingKeys);
      }
    } catch (e) {
      if (kDebugMode) print('[LocalChatStorage] saveMessage error: $e');
    }
  }

  /// Update delivery status of a message locally
  static Future<void> updateDeliveryStatus(String conversationId, String messageId, String status) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_msgPrefix$conversationId';
      final raw = prefs.getString(key);
      if (raw == null) return;

      final List decoded = jsonDecode(raw) as List;
      final list = decoded.map((e) => Map<String, dynamic>.from(e)).toList();

      final idx = list.indexWhere((m) => m['id'] == messageId);
      if (idx >= 0) {
        list[idx]['deliveryStatus'] = status;
        await prefs.setString(key, jsonEncode(list));
      }
    } catch (_) {}
  }

  /// Get the last message for a conversation
  static Future<MessageModel?> getLastMessage(String conversationId) async {
    final msgs = await getMessages(conversationId);
    if (msgs.isEmpty) return null;
    return msgs.last;
  }

  /// Load all recent call logs
  static Future<List<CallLogModel>> getCallLogs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_callLogsKey);
      if (raw == null || raw.isEmpty) return [];

      final List decoded = jsonDecode(raw) as List;
      return decoded.map((e) => CallLogModel.fromJson(Map<String, dynamic>.from(e))).toList();
    } catch (e) {
      if (kDebugMode) print('[LocalChatStorage] getCallLogs error: $e');
      return [];
    }
  }

  /// Save a call log to local device storage
  static Future<void> saveCallLog(CallLogModel log) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final logs = await getCallLogs();
      logs.insert(0, log);
      if (logs.length > 100) logs.removeRange(100, logs.length);
      await prefs.setString(_callLogsKey, jsonEncode(logs.map((e) => e.toJson()).toList()));
    } catch (e) {
      if (kDebugMode) print('[LocalChatStorage] saveCallLog error: $e');
    }
  }
}
