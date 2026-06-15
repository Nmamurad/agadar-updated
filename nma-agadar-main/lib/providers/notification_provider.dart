import 'package:flutter/foundation.dart';
import '../models/notification_model.dart';
import '../services/api_service.dart';

class NotificationProvider extends ChangeNotifier {
  final ApiService _apiService;

  List<Notification> _notifications = [];
  bool _isLoading = false;
  String? _error;

  NotificationProvider({required ApiService apiService}) : _apiService = apiService;

  // Getters
  List<Notification> get notifications => _notifications;
  List<Notification> get unreadNotifications =>
      _notifications.where((n) => !n.isRead).toList();
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get unreadCount => unreadNotifications.length;

  Future<void> fetchNotifications() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final notificationsList = await _apiService.getNotifications();
      _notifications = notificationsList
          .whereType<Map>()
          .map((json) => _parseNotification(Map<String, dynamic>.from(json)))
          .toList();

      _sortNotifications();
    } catch (e) {
      _error = 'Failed to load notifications: $e';
      debugPrint(_error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> markAsRead(String notificationId) async {
    try {
      await _apiService.markNotificationAsRead(notificationId);

      // Update local state
      final index = _notifications.indexWhere((n) => n.id == notificationId);
      if (index != -1) {
        final notification = _notifications[index];
        _notifications[index] = Notification(
          id: notification.id,
          userId: notification.userId,
          title: notification.title,
          body: notification.body,
          type: notification.type,
          data: notification.data,
          createdAt: notification.createdAt,
          readAt: DateTime.now(),
          relatedAlertId: notification.relatedAlertId,
          isPinned: notification.isPinned,
        );
        _sortNotifications();
        notifyListeners();
      }
    } catch (e) {
      _error = 'Failed to mark notification as read: $e';
      debugPrint(_error);
    }
  }

  Future<void> markAllAsRead() async {
    for (final notification in unreadNotifications) {
      await markAsRead(notification.id);
    }
  }

  void clearNotifications() {
    _notifications.clear();
    notifyListeners();
  }

  void togglePin(String notificationId) {
    final index = _notifications.indexWhere((n) => n.id == notificationId);
    if (index != -1) {
      final notification = _notifications[index];
      _notifications[index] = Notification(
        id: notification.id,
        userId: notification.userId,
        title: notification.title,
        body: notification.body,
        type: notification.type,
        data: notification.data,
        createdAt: notification.createdAt,
        readAt: notification.readAt,
        relatedAlertId: notification.relatedAlertId,
        isPinned: !notification.isPinned,
      );
      _sortNotifications();
      notifyListeners();
    }
  }

  Notification _parseNotification(Map<String, dynamic> json) {
    final readAtRaw = json['readAt'];
    final createdAtRaw = json['createdAt'] ?? json['timestamp'];

    return Notification(
      id: (json['id'] ?? DateTime.now().millisecondsSinceEpoch.toString()) as String,
      userId: (json['userId'] ?? 'current-user') as String,
      title: (json['title'] ?? 'Notification') as String,
      body: (json['body'] ?? json['message'] ?? '') as String,
      type: (json['type'] ?? json['category'] ?? 'alert') as String,
      data: (json['data'] as Map?)?.cast<String, dynamic>(),
      createdAt: _parseDateTime(createdAtRaw) ?? DateTime.now(),
      readAt: _parseDateTime(readAtRaw) ??
          ((json['isRead'] == true) ? DateTime.now() : null),
      relatedAlertId: json['relatedAlertId'] as String?,
      isPinned: json['isPinned'] as bool? ?? false,
    );
  }

  DateTime? _parseDateTime(Object? value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }

  void _sortNotifications() {
    _notifications.sort((a, b) {
      if (a.isPinned != b.isPinned) {
        return a.isPinned ? -1 : 1;
      }
      return b.createdAt.compareTo(a.createdAt);
    });
  }
}
