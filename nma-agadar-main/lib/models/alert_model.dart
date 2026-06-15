enum AlertSeverity { critical, high, medium, low }
enum AlertCategory { earthquake, flood, fire, weather, accident, other }
enum AlertStatus { active, resolved, expired }

class Alert {
  final String id;
  final String title;
  final String description;
  final AlertCategory category;
  final AlertSeverity severity;
  final AlertStatus status;
  final DateTime timestamp;
  final DateTime? expiryTime;
  final double latitude;
  final double longitude;
  final double radiusKm;
  final int affectedPeople;
  final String sourceAgency;
  final List<String> tags;
  final bool isVerified;
  final String? imageUrl;

  Alert({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.severity,
    required this.status,
    required this.timestamp,
    this.expiryTime,
    required this.latitude,
    required this.longitude,
    required this.radiusKm,
    required this.affectedPeople,
    required this.sourceAgency,
    required this.tags,
    required this.isVerified,
    this.imageUrl,
  });

  factory Alert.fromJson(Map<String, dynamic> json) {
    return Alert(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      category: AlertCategory.values.byName(json['category'] as String? ?? 'other'),
      severity: AlertSeverity.values.byName(json['severity'] as String? ?? 'medium'),
      status: AlertStatus.values.byName(json['status'] as String? ?? 'active'),
      timestamp: DateTime.parse(json['timestamp'] as String),
      expiryTime: json['expiryTime'] != null ? DateTime.parse(json['expiryTime'] as String) : null,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      radiusKm: (json['radiusKm'] as num?)?.toDouble() ?? 5.0,
      affectedPeople: json['affectedPeople'] as int? ?? 0,
      sourceAgency: json['sourceAgency'] as String,
      tags: List<String>.from(json['tags'] as List? ?? []),
      isVerified: json['isVerified'] as bool? ?? false,
      imageUrl: json['imageUrl'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category.name,
      'severity': severity.name,
      'status': status.name,
      'timestamp': timestamp.toIso8601String(),
      'expiryTime': expiryTime?.toIso8601String(),
      'latitude': latitude,
      'longitude': longitude,
      'radiusKm': radiusKm,
      'affectedPeople': affectedPeople,
      'sourceAgency': sourceAgency,
      'tags': tags,
      'isVerified': isVerified,
      'imageUrl': imageUrl,
    };
  }

  String get categoryIcon {
    switch (category) {
      case AlertCategory.earthquake:
        return '🌍';
      case AlertCategory.flood:
        return '🌊';
      case AlertCategory.fire:
        return '🔥';
      case AlertCategory.weather:
        return '⛈️';
      case AlertCategory.accident:
        return '🚗';
      case AlertCategory.other:
        return '⚠️';
    }
  }

  String get severityColor {
    switch (severity) {
      case AlertSeverity.critical:
        return '#FF0000';
      case AlertSeverity.high:
        return '#FF5500';
      case AlertSeverity.medium:
        return '#FFB300';
      case AlertSeverity.low:
        return '#00CC00';
    }
  }
}
