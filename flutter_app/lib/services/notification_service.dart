import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

/// Background message handler - must be a top-level function
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('FCM background message: ${message.messageId}');
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  static Timer? _deadlineTimer;
  static bool _initialized = false;

  /// Android notification channel for order deadlines
  static const AndroidNotificationChannel _orderChannel =
      AndroidNotificationChannel(
    'stitchhub_orders',
    'Order Deadlines',
    description: 'Notifications for upcoming and overdue order deadlines',
    importance: Importance.high,
  );

  /// Initialize Firebase Messaging + local notifications
  static Future<void> initialize() async {
    if (_initialized) return;

    // Register background handler
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Create the Android notification channel
    await _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_orderChannel);

    // Initialize local notifications
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: iosInit,
    );
    await _notifications.initialize(initSettings);

    // Request permission (Android 13+ / iOS)
    await _requestPermission();

    // Listen for foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final notification = message.notification;
      if (notification != null) {
        showNotification(
          id: message.hashCode,
          title: notification.title ?? '',
          body: notification.body ?? '',
        );
      }
    });

    _initialized = true;
  }

  /// Request notification permissions gracefully
  static Future<void> _requestPermission() async {
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );
    } catch (e) {
      debugPrint('Notification permission request failed: $e');
    }
  }

  /// Get FCM token and send to server
  static Future<String?> getFCMToken() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        debugPrint('FCM Token: $token');
        await _sendTokenToServer(token);
      }

      // Listen for token refresh
      FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
        _sendTokenToServer(newToken);
      });

      return token;
    } catch (e) {
      debugPrint('Error getting FCM token: $e');
      return null;
    }
  }

  /// Send FCM token to the backend
  static Future<void> _sendTokenToServer(String fcmToken) async {
    try {
      await ApiService.saveFCMToken(fcmToken);
    } catch (e) {
      debugPrint('Error sending FCM token to server: $e');
    }
  }

  /// Check order deadlines and show notifications for upcoming/overdue orders
  static Future<void> checkOrderDeadlines() async {
    try {
      final result = await ApiService.getOrders();
      final orders = result['orders'];
      if (orders == null || orders is! List) return;

      final prefs = await SharedPreferences.getInstance();
      final shownKeys =
          prefs.getStringList('shown_deadline_notifications') ?? [];
      final newShownKeys = <String>[...shownKeys];
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      for (final order in orders) {
        final status = (order['status'] ?? '').toString().toLowerCase();
        // Skip delivered or cancelled orders
        if (status == 'delivered' || status == 'cancelled') continue;

        final deadlineStr = order['deadline']?.toString();
        if (deadlineStr == null || deadlineStr.isEmpty) continue;

        final deadline = DateTime.tryParse(deadlineStr);
        if (deadline == null) continue;

        final deadlineDay =
            DateTime(deadline.year, deadline.month, deadline.day);
        final diff = deadlineDay.difference(today).inDays;
        final description = order['description'] ?? '';
        final orderId = order['id']?.toString() ?? '';

        String? message;
        String notifKey;

        if (diff < 0) {
          // Overdue
          final overdueDays = diff.abs();
          message =
              'طلب متأخر! $description - كان المفروض يخلص من $overdueDays يوم';
          notifKey =
              'overdue_${orderId}_${today.toIso8601String().split('T')[0]}';
        } else if (diff == 1) {
          message = 'فاضل يوم واحد على طلب $description';
          notifKey = 'day1_$orderId';
        } else if (diff == 3) {
          message = 'فاضل 3 أيام على طلب $description';
          notifKey = 'day3_$orderId';
        } else if (diff == 7) {
          message = 'فاضل أسبوع على طلب $description';
          notifKey = 'day7_$orderId';
        } else if (diff == 14) {
          message = 'فاضل أسبوعين على طلب $description';
          notifKey = 'day14_$orderId';
        } else if (diff == 30) {
          message = 'فاضل شهر على طلب $description';
          notifKey = 'day30_$orderId';
        } else {
          continue;
        }

        // Skip if already shown
        if (newShownKeys.contains(notifKey)) continue;

        await showNotification(
          id: notifKey.hashCode,
          title: diff < 0 ? 'طلب متأخر!' : 'تذكير بموعد التسليم',
          body: message,
        );

        newShownKeys.add(notifKey);
      }

      // Persist shown notifications (keep only last 500 to avoid bloat)
      if (newShownKeys.length > 500) {
        newShownKeys.removeRange(0, newShownKeys.length - 500);
      }
      await prefs.setStringList('shown_deadline_notifications', newShownKeys);
    } catch (e) {
      debugPrint('Error checking order deadlines: $e');
    }
  }

  /// Show a local notification
  static Future<void> showNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'stitchhub_orders',
      'Order Deadlines',
      channelDescription:
          'Notifications for upcoming and overdue order deadlines',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    const iosDetails = DarwinNotificationDetails();
    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );
    await _notifications.show(id, title, body, details);
  }

  /// Start periodic deadline checker (every hour)
  static void startDeadlineChecker() {
    // Run immediately on start
    checkOrderDeadlines();

    // Then check every hour
    _deadlineTimer?.cancel();
    _deadlineTimer = Timer.periodic(
      const Duration(hours: 1),
      (_) => checkOrderDeadlines(),
    );
  }

  /// Stop the periodic deadline checker
  static void stopDeadlineChecker() {
    _deadlineTimer?.cancel();
    _deadlineTimer = null;
  }
}
