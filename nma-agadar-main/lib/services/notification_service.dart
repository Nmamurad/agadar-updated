import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';

import 'api_service.dart';

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse notificationResponse) {
  // Background tap callback required by flutter_local_notifications.
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  late FlutterLocalNotificationsPlugin _notificationsPlugin;
  final StreamController<String?> _tapPayloadController =
      StreamController<String?>.broadcast();
  StreamSubscription<RemoteMessage>? _fcmMessageSubscription;
  StreamSubscription<String>? _fcmTokenRefreshSubscription;
  ApiService? _apiService;
  bool _isInitialized = false;
  String? _launchPayload;

  factory NotificationService() {
    return _instance;
  }

  NotificationService._internal();

  Stream<String?> get onNotificationTap => _tapPayloadController.stream;
  String? get launchPayload => _launchPayload;

  Future<void> initialize({ApiService? apiService}) async {
    if (_isInitialized) {
      await _syncFcmToken();
      return;
    }

    _apiService = apiService;
    _notificationsPlugin = FlutterLocalNotificationsPlugin();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (notificationResponse) {
        _tapPayloadController.add(notificationResponse.payload);
      },
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    try {
      final launchDetails = await _notificationsPlugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        _launchPayload = launchDetails?.notificationResponse?.payload;
      }
    } catch (e) {
      debugPrint('Warning: getNotificationAppLaunchDetails failed: $e');
    }

    await _setupFirebaseMessaging();
    _isInitialized = true;
  }

  Future<void> _setupFirebaseMessaging() async {
    try {
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      await _syncFcmToken();

      _fcmMessageSubscription?.cancel();
      _fcmMessageSubscription = FirebaseMessaging.onMessage.listen(
        (RemoteMessage message) {
          final notification = message.notification;
          if (notification == null) return;

          showNotification(
            title: notification.title ?? 'Emergency alert',
            body: notification.body ?? '',
            id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
            payload: message.data.isEmpty ? null : message.data.toString(),
            priority: _priorityFromData(message.data),
          );
        },
      );

      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        _tapPayloadController.add(message.data.isEmpty ? null : message.data.toString());
      });

      _fcmTokenRefreshSubscription?.cancel();
      _fcmTokenRefreshSubscription = FirebaseMessaging.instance.onTokenRefresh.listen(
        (token) async {
          final apiService = _apiService;
          if (apiService != null && FirebaseAuth.instance.currentUser != null) {
            await apiService.registerFcmToken(token);
          }
        },
      );
    } catch (e) {
      debugPrint('Warning: Firebase Messaging setup failed: $e');
    }
  }

  Future<void> _syncFcmToken() async {
    final apiService = _apiService;
    final user = FirebaseAuth.instance.currentUser;
    if (apiService == null || user == null) return;

    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await apiService.registerFcmToken(token);
      }
    } catch (e) {
      debugPrint('Warning: failed to sync FCM token: $e');
    }
  }

  Future<void> showNotification({
    required String title,
    required String body,
    required int id,
    String? payload,
    required String priority,
  }) async {
    try {
      final androidDetails = AndroidNotificationDetails(
        'alerts_channel',
        'Emergency Alerts',
        channelDescription: 'Notifications for emergency alerts',
        importance: _getImportance(priority),
        priority: _getPriority(priority),
        autoCancel: true,
        enableVibration: true,
        color: _getPriorityColor(priority),
      );

      final iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        badgeNumber: 1,
      );

      final notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _notificationsPlugin.show(
        id,
        title,
        body,
        notificationDetails,
        payload: payload,
      );
    } catch (e) {
      debugPrint('Error showing notification: $e');
    }
  }

  Future<void> cancelNotification(int id) async {
    await _notificationsPlugin.cancel(id);
  }

  Future<void> cancelAllNotifications() async {
    await _notificationsPlugin.cancelAll();
  }

  String _priorityFromData(Map<String, dynamic> data) {
    final severity = (data['severity'] ?? data['priority'] ?? '').toString().toLowerCase();
    switch (severity) {
      case 'critical':
      case 'red':
      case 'high':
        return 'critical';
      case 'yellow':
      case 'medium':
        return 'medium';
      case 'blue':
      case 'low':
        return 'low';
      default:
        return 'high';
    }
  }

  Importance _getImportance(String priority) {
    switch (priority) {
      case 'critical':
      case 'high':
        return Importance.high;
      case 'medium':
        return Importance.defaultImportance;
      case 'low':
        return Importance.low;
      default:
        return Importance.defaultImportance;
    }
  }

  Priority _getPriority(String priority) {
    switch (priority) {
      case 'critical':
      case 'high':
        return Priority.high;
      case 'medium':
        return Priority.defaultPriority;
      case 'low':
        return Priority.low;
      default:
        return Priority.defaultPriority;
    }
  }

  Color _getPriorityColor(String priority) {
    switch (priority) {
      case 'critical':
        return Colors.red;
      case 'high':
        return Colors.orange;
      case 'medium':
        return Colors.amber;
      case 'low':
        return Colors.green;
      default:
        return Colors.blue;
    }
  }
}
