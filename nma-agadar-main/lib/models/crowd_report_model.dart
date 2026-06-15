class CrowdReport {
  final String id;
  final String title;
  final String description;
  final double latitude;
  final double longitude;
  final String reporterId;
  final bool approved;

  CrowdReport({
    required this.id,
    required this.title,
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.reporterId,
    this.approved = false,
  });

  factory CrowdReport.fromMap(Map<String, dynamic> map, String id) {
    return CrowdReport(
      id: id,
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      reporterId: map['reporterId'] as String? ?? '',
      approved: map['approved'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'latitude': latitude,
      'longitude': longitude,
      'reporterId': reporterId,
      'approved': approved,
    };
  }
}
