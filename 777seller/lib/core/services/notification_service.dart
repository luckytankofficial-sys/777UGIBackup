import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';

class NotificationService {
  NotificationService._internal();
  static final NotificationService instance = NotificationService._internal();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  static const String channelId = '777_trade_notifications';
  static const String channelName = '777 Trade Updates';
  static const String channelDescription =
      'Real-time alerts for approved, rejected, and completed USDT deposits';

  Future<void> initialize() async {
    if (_initialized) return;

    // Android initialization settings
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // Darwin / iOS initialization settings
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    final InitializationSettings initSettings = const InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    try {
      await _localNotifications.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          debugPrint(
              '[NotificationService] Notification clicked with payload: ${response.payload}');
        },
      );

      // Create Android Notification Channel
      if (Platform.isAndroid) {
        final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
            _localNotifications.resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();

        const AndroidNotificationChannel channel = AndroidNotificationChannel(
          channelId,
          channelName,
          description: channelDescription,
          importance: Importance.max,
          enableVibration: true,
          playSound: true,
        );

        await androidPlugin?.createNotificationChannel(channel);
        // Explicitly request notification permission immediately on app startup / install
        await requestPermission();
      }

      _initialized = true;
      debugPrint('[NotificationService] Initialized successfully');
    } catch (e) {
      debugPrint('[NotificationService] Initialization error: $e');
    }
  }

  /// Check if notification permission is currently granted
  Future<bool> isPermissionGranted() async {
    try {
      if (Platform.isAndroid || Platform.isIOS) {
        final status = await Permission.notification.status;
        return status.isGranted;
      }
    } catch (_) {}
    return true;
  }

  /// Request runtime permission from the OS
  Future<bool> requestPermission() async {
    try {
      if (Platform.isAndroid) {
        final current = await Permission.notification.status;
        if (current.isGranted) return true;

        final reqStatus = await Permission.notification.request();
        if (reqStatus.isGranted) return true;

        // Secondary fallback via flutter_local_notifications plugin
        final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
            _localNotifications.resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        final bool? granted = await androidPlugin?.requestNotificationsPermission();
        return granted ?? false;
      } else if (Platform.isIOS) {
        final status = await Permission.notification.request();
        return status.isGranted;
      }
    } catch (e) {
      debugPrint('[NotificationService] Request permission error: $e');
    }
    return false;
  }

  /// Show a real OS system notification in the notification bar
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    bool isApproved = true,
  }) async {
    try {
      final AndroidNotificationDetails androidDetails =
          AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.max,
        priority: Priority.max,
        ticker: title,
        showWhen: true,
        enableVibration: true,
        playSound: true,
        visibility: NotificationVisibility.public,
        icon: '@mipmap/ic_launcher',
        color: isApproved ? const Color(0xFF138808) : const Color(0xFFD32F2F),
        styleInformation: BigTextStyleInformation(
          body,
          contentTitle: title,
          summaryText: isApproved ? 'Approved ✅' : 'Rejected ❌',
        ),
      );

      const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      final NotificationDetails platformDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _localNotifications.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: platformDetails,
        payload: payload,
      );
      debugPrint('[NotificationService] System notification posted: $title');
    } catch (e) {
      debugPrint('[NotificationService] Failed to post system notification: $e');
    }
  }
}
