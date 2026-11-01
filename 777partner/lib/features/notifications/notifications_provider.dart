import "dart:async";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "../../core/network/api_client.dart";
import "../../core/services/notification_service.dart";
import "../../core/storage/secure_storage.dart";
import "../auth/auth_controller.dart";

class PartnerNotificationItem {
  final String id;
  final String title;
  final String body;
  final String timestamp;
  final bool isRead;
  final String type; // 'signup', 'deposit_created', 'deposit_approved', 'deposit_rejected', 'payout_settled', 'commission_changed', 'info'
  final Map<String, dynamic>? data;

  PartnerNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.timestamp,
    this.isRead = false,
    this.type = "info",
    this.data,
  });

  PartnerNotificationItem copyWith({
    String? id,
    String? title,
    String? body,
    String? timestamp,
    bool? isRead,
    String? type,
    Map<String, dynamic>? data,
  }) {
    return PartnerNotificationItem(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      type: type ?? this.type,
      data: data ?? this.data,
    );
  }

  factory PartnerNotificationItem.fromJson(Map<String, dynamic> json, {bool isRead = false}) {
    return PartnerNotificationItem(
      id: json["id"]?.toString() ?? "",
      title: json["title"]?.toString() ?? "",
      body: json["body"]?.toString() ?? "",
      timestamp: json["timestamp"]?.toString() ?? DateTime.now().toIso8601String(),
      isRead: isRead,
      type: json["type"]?.toString() ?? "info",
      data: json["data"] is Map ? Map<String, dynamic>.from(json["data"] as Map) : null,
    );
  }
}

class PartnerNotificationsNotifier extends Notifier<List<PartnerNotificationItem>> {
  final Set<String> _readIds = {};
  final Set<String> _alertedIds = {};
  DateTime? _lastReadTimestamp;
  Timer? _pollingTimer;
  bool _isInitialFetch = true;
  bool _storageLoaded = false;

  @override
  List<PartnerNotificationItem> build() {
    _loadStoredReadState();
    _startPolling();
    ref.onDispose(() {
      _pollingTimer?.cancel();
    });
    Future.microtask(() => fetchNotifications());
    return [];
  }

  Future<void> _loadStoredReadState() async {
    try {
      final storage = SecureStorage();
      final tsStr = await storage.getLastReadNotificationsTimestamp();
      if (tsStr != null && tsStr.isNotEmpty) {
        _lastReadTimestamp = DateTime.tryParse(tsStr);
      }
      final ids = await storage.getReadNotificationIds();
      _readIds.addAll(ids);
      _storageLoaded = true;

      // Re-evaluate state if already populated
      if (state.isNotEmpty) {
        state = state.map((item) => item.copyWith(isRead: _isItemRead(item))).toList();
      }
    } catch (_) {}
  }

  bool _isItemRead(PartnerNotificationItem item) {
    if (item.isRead) return true;
    if (_readIds.contains(item.id)) return true;
    if (_lastReadTimestamp != null) {
      final dt = DateTime.tryParse(item.timestamp);
      if (dt != null && !dt.isAfter(_lastReadTimestamp!)) {
        return true;
      }
    }
    return false;
  }

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      fetchNotifications();
    });
  }

  Future<void> fetchNotifications() async {
    final auth = ref.read(authControllerProvider);
    final partnerId = auth.partnerId;
    if (partnerId == null || partnerId.isEmpty) return;

    if (!_storageLoaded) {
      await _loadStoredReadState();
    }

    final dio = ref.read(dioProvider);

    try {
      final res = await dio.get("/partner/notifications/$partnerId");
      if (res.statusCode == 200 && res.data != null && res.data["notifications"] is List) {
        final List notifs = res.data["notifications"];

        // If backend returned lastReadAt and it's newer, adopt it
        final serverLastReadAt = res.data["lastReadAt"]?.toString();
        if (serverLastReadAt != null && serverLastReadAt.isNotEmpty) {
          final sDt = DateTime.tryParse(serverLastReadAt);
          if (sDt != null && (_lastReadTimestamp == null || sDt.isAfter(_lastReadTimestamp!))) {
            _lastReadTimestamp = sDt;
            SecureStorage().setLastReadNotificationsTimestamp(serverLastReadAt);
          }
        }

        final List<PartnerNotificationItem> items = [];

        for (final n in notifs) {
          final nMap = Map<String, dynamic>.from(n as Map);
          final id = nMap["id"]?.toString() ?? "";
          final ts = nMap["timestamp"]?.toString() ?? "";
          final serverIsRead = nMap["isRead"] == true;

          final notifTime = DateTime.tryParse(ts);
          final bool isRead = serverIsRead ||
              _readIds.contains(id) ||
              (_lastReadTimestamp != null && notifTime != null && !notifTime.isAfter(_lastReadTimestamp!));

          final item = PartnerNotificationItem.fromJson(
            nMap,
            isRead: isRead,
          );
          items.add(item);

          // Trigger OS notification in system tray only if UNREAD and hasn't been alerted yet
          if (!_isInitialFetch && !isRead && !_alertedIds.contains(id)) {
            _alertedIds.add(id);
            final int notifId = id.hashCode & 0x7FFFFFFF;
            NotificationService.instance.showNotification(
              id: notifId,
              title: item.title,
              body: item.body,
              payload: id,
            );
          } else if (_isInitialFetch || isRead) {
            _alertedIds.add(id);
          }
        }

        _isInitialFetch = false;
        state = items;
      }
    } catch (_) {}
  }

  Future<void> markAsRead(String id) async {
    _readIds.add(id);
    state = state.map((item) {
      if (item.id == id) {
        return item.copyWith(isRead: true);
      }
      return item;
    }).toList();

    try {
      final storage = SecureStorage();
      await storage.saveReadNotificationIds(_readIds.toList());
    } catch (_) {}
  }

  Future<void> markAllAsRead() async {
    final now = DateTime.now();
    _lastReadTimestamp = now;
    for (final item in state) {
      _readIds.add(item.id);
    }
    state = state.map((item) => item.copyWith(isRead: true)).toList();

    // Persist locally
    try {
      final storage = SecureStorage();
      await storage.setLastReadNotificationsTimestamp(now.toIso8601String());
      await storage.saveReadNotificationIds(_readIds.toList());
    } catch (_) {}

    // Persist to backend
    try {
      final auth = ref.read(authControllerProvider);
      final partnerId = auth.partnerId;
      if (partnerId != null && partnerId.isNotEmpty) {
        final dio = ref.read(dioProvider);
        await dio.post("/partner/notifications/mark-read", data: {
          "partnerId": partnerId,
          "lastReadAt": now.toIso8601String(),
        });
      }
    } catch (_) {}
  }
}

final partnerNotificationsProvider =
    NotifierProvider<PartnerNotificationsNotifier, List<PartnerNotificationItem>>(PartnerNotificationsNotifier.new);

final partnerUnreadCountProvider = Provider<int>((ref) {
  final notifs = ref.watch(partnerNotificationsProvider);
  return notifs.where((n) => !n.isRead).length;
});
