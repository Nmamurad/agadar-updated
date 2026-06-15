class EmergencyContact {
  final String id;
  final String name;
  final String phone;
  final String? email;
  final String? category; // Police, Fire, Hospital, etc.
  final double? latitude;
  final double? longitude;
  final String? address;
  final bool isVerified;
  final DateTime createdAt;

  EmergencyContact({
    required this.id,
    required this.name,
    required this.phone,
    this.email,
    this.category,
    this.latitude,
    this.longitude,
    this.address,
    required this.isVerified,
    required this.createdAt,
  });

  factory EmergencyContact.fromJson(Map<String, dynamic> json) {
    return EmergencyContact(
      id: json['id'] as String,
      name: json['name'] as String,
      phone: json['phone'] as String,
      email: json['email'] as String?,
      category: json['category'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      address: json['address'] as String?,
      isVerified: json['isVerified'] as bool? ?? false,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'email': email,
      'category': category,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'isVerified': isVerified,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  String get categoryIcon {
    switch (category) {
      case 'Police':
        return '🚔';
      case 'Fire':
        return '🚒';
      case 'Hospital':
        return '🏥';
      case 'Ambulance':
        return '🚑';
      case 'Military':
        return '🪖';
      default:
        return '📞';
    }
  }
}
