import "dart:async";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "../../core/network/api_client.dart";
import "../../core/services/notification_service.dart";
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
  Timer? _pollingTimer;
  bool _isInitialFetch = true;

  @override
  List<PartnerNotificationItem> build() {
    _startPolling();
    ref.onDispose(() {
      _pollingTimer?.cancel();
    });
    Future.microtask(() => fetchNotifications());
    return [];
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

    final dio = ref.read(dioProvider);

    try {
      final res = await dio.get("/partner/notifications/$partnerId");
      if (res.statusCode == 200 && res.data != null && res.data["notifications"] is List) {
        final List notifs = res.data["notifications"];
        final List<PartnerNotificationItem> items = [];

        for (final n in notifs) {
          final id = n["id"]?.toString() ?? "";
          final isRead = _readIds.contains(id);
          final item = PartnerNotificationItem.fromJson(
            Map<String, dynamic>.from(n as Map),
            isRead: isRead,
          );
          items.add(item);

          // Trigger OS notification in system tray if this notification hasn't been alerted yet
          if (!_isInitialFetch && !_alertedIds.contains(id)) {
            _alertedIds.add(id);
            final int notifId = id.hashCode & 0x7FFFFFFF;
            NotificationService.instance.showNotification(
              id: notifId,
              title: item.title,
              body: item.body,
              payload: id,
            );
          } else if (_isInitialFetch) {
            _alertedIds.add(id);
          }
        }

        _isInitialFetch = false;
        state = items;
      }
    } catch (_) {}
  }

  void markAsRead(String id) {
    _readIds.add(id);
    state = state.map((item) {
      if (item.id == id) {
        return item.copyWith(isRead: true);
      }
      return item;
    }).toList();
  }

  void markAllAsRead() {
    for (final item in state) {
      _readIds.add(item.id);
    }
    state = state.map((item) => item.copyWith(isRead: true)).toList();
  }
}

final partnerNotificationsProvider =
    NotifierProvider<PartnerNotificationsNotifier, List<PartnerNotificationItem>>(PartnerNotificationsNotifier.new);

final partnerUnreadCountProvider = Provider.autoDispose<int>((ref) {
  final notifs = ref.watch(partnerNotificationsProvider);
  return notifs.where((n) => !n.isRead).length;
});
