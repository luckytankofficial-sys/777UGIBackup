import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/models/audit_record.dart';
import 'auth_service.dart';

class AuditHistoryService {
  static final ValueNotifier<List<AuditRecord>> historyNotifier =
      ValueNotifier<List<AuditRecord>>([]);

  /// Dynamically scope audit records key strictly per logged-in Agent
  static Future<String> _getStorageKey() async {
    final partner = await AuthService.getCurrentPartner();
    final id = (partner['id'] ?? '').trim();
    if (id.isNotEmpty) return '777_audit_records_agent_$id';
    final email = (partner['email'] ?? '').trim().toLowerCase();
    if (email.isNotEmpty) return '777_audit_records_agent_$email';
    return '777_audit_records_guest';
  }

  /// Load cached history strictly for currently authenticated agent
  static Future<List<AuditRecord>> getHistory() async {
    try {
      final key = await _getStorageKey();
      final prefs = await SharedPreferences.getInstance();
      final rawList = prefs.getStringList(key);
      if (rawList != null && rawList.isNotEmpty) {
        final records = rawList
            .map((item) {
              try {
                return AuditRecord.fromJson(item);
              } catch (_) {
                return null;
              }
            })
            .whereType<AuditRecord>()
            .toList();

        // Sort descending by timestamp (newest first)
        records.sort((a, b) => b.timestamp.compareTo(a.timestamp));
        historyNotifier.value = List.unmodifiable(records);
        return records;
      }
    } catch (e) {
      debugPrint('[AuditHistoryService] Error loading history: $e');
    }
    historyNotifier.value = [];
    return [];
  }

  /// Save new audit record into current agent local storage
  static Future<void> saveAudit(AuditRecord record) async {
    try {
      final key = await _getStorageKey();
      final prefs = await SharedPreferences.getInstance();
      final current = await getHistory();

      // Avoid exact duplicate hash within 5 seconds
      final updated = [
        record,
        ...current.where((r) =>
            r.id != record.id &&
            !(r.txHash.toLowerCase() == record.txHash.toLowerCase() &&
                DateTime.now().difference(r.timestamp).inSeconds < 5)),
      ];

      // Keep up to 200 recent records per agent
      final trimmed = updated.take(200).toList();
      final jsonList = trimmed.map((r) => r.toJson()).toList();
      await prefs.setStringList(key, jsonList);
      historyNotifier.value = List.unmodifiable(trimmed);
      debugPrint('[AuditHistoryService] Saved audit for key $key: ${record.txHash} (Total: ${trimmed.length})');
    } catch (e) {
      debugPrint('[AuditHistoryService] Error saving audit: $e');
    }
  }

  /// Delete a single audit record for current agent
  static Future<void> deleteRecord(String id) async {
    try {
      final key = await _getStorageKey();
      final prefs = await SharedPreferences.getInstance();
      final current = await getHistory();
      final updated = current.where((r) => r.id != id).toList();
      await prefs.setStringList(key, updated.map((r) => r.toJson()).toList());
      historyNotifier.value = List.unmodifiable(updated);
    } catch (e) {
      debugPrint('[AuditHistoryService] Error deleting record: $e');
    }
  }

  /// Clear all audit history for current agent only
  static Future<void> clearHistory() async {
    try {
      final key = await _getStorageKey();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(key);
      historyNotifier.value = [];
    } catch (e) {
      debugPrint('[AuditHistoryService] Error clearing history: $e');
    }
  }
}
