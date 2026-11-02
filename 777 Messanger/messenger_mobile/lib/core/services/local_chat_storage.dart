import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/message_model.dart';

class LocalChatStorage {
  static const String _msgPrefix = '777_msgs_';
  static const String _convListKey = '777_local_conv_keys';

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
}
