class Notification {
  final String id;
  final String userId;
  final String title;
  final String body;
  final String type; // alert, news, reminder, emergency
  final Map<String, dynamic>? data;
  final DateTime createdAt;
  final DateTime? readAt;
  final String? relatedAlertId;
  final bool isPinned;

  Notification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    this.data,
    required this.createdAt,
    this.readAt,
    this.relatedAlertId,
    this.isPinned = false,
  });

  bool get isRead => readAt != null;

  factory Notification.fromJson(Map<String, dynamic> json) {
    return Notification(
      id: json['id'] as String,
      userId: json['userId'] as String,
      title: json['title'] as String,
      body: json['body'] as String,
      type: json['type'] as String,
      data: json['data'] as Map<String, dynamic>?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      readAt: json['readAt'] != null ? DateTime.parse(json['readAt'] as String) : null,
      relatedAlertId: json['relatedAlertId'] as String?,
      isPinned: json['isPinned'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'body': body,
      'type': type,
      'data': data,
      'createdAt': createdAt.toIso8601String(),
      'readAt': readAt?.toIso8601String(),
      'relatedAlertId': relatedAlertId,
      'isPinned': isPinned,
    };
  }

  String get typeIcon {
    switch (type) {
      case 'alert':
        return '⚠️';
      case 'news':
        return '📰';
      case 'reminder':
        return '🔔';
      case 'emergency':
        return '🚨';
      default:
        return '📬';
    }
  }
}
