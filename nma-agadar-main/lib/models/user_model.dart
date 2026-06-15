enum UserRole { admin, user, responder }
enum UserLanguage { ku, ar, en }

class AppUser {
  final String uid;
  final String email;
  final String? displayName;
  final String? phone;
  final String? photoUrl;
  final UserRole role;
  final DateTime createdAt;
  final DateTime? lastLogin;
  final String? location;
  final DateTime? dateOfBirth;
  final double? latitude;
  final double? longitude;
  final bool isVerified;
  final bool receiveNotifications;
  final UserLanguage language;
  final bool enableLocationTracking;
  final List<String> subscribedCategories; // earthquake, flood, fire, etc.

  AppUser({
    required this.uid,
    required this.email,
    this.displayName,
    this.phone,
    this.photoUrl,
    required this.role,
    required this.createdAt,
    this.lastLogin,
    this.location,
    this.dateOfBirth,
    this.latitude,
    this.longitude,
    this.isVerified = false,
    this.receiveNotifications = true,
    this.language = UserLanguage.en,
    this.enableLocationTracking = false,
    this.subscribedCategories = const [],
  });

  // Convert to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'phone': phone,
      'photoUrl': photoUrl,
      'role': role.toString().split('.').last,
      'createdAt': createdAt.toIso8601String(),
      'lastLogin': lastLogin?.toIso8601String(),
      'location': location,
      'dateOfBirth': dateOfBirth?.toIso8601String(),
      'latitude': latitude,
      'longitude': longitude,
      'isVerified': isVerified,
      'receiveNotifications': receiveNotifications,
      'language': language.toString().split('.').last,
      'enableLocationTracking': enableLocationTracking,
      'subscribedCategories': subscribedCategories,
    };
  }

  // Create from Map
  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      uid: map['uid'] as String,
      email: map['email'] as String,
      displayName: map['displayName'] as String?,
      phone: map['phone'] as String?,
      photoUrl: map['photoUrl'] as String?,
      role: _parseRole(map['role'] as String?),
      createdAt: DateTime.parse(map['createdAt'] as String),
      lastLogin: map['lastLogin'] != null ? DateTime.parse(map['lastLogin'] as String) : null,
      location: map['location'] as String?,
      dateOfBirth: map['dateOfBirth'] != null ? DateTime.parse(map['dateOfBirth'] as String) : null,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      isVerified: map['isVerified'] as bool? ?? false,
      receiveNotifications: map['receiveNotifications'] as bool? ?? true,
      language: _parseLanguage(map['language'] as String?),
      enableLocationTracking: map['enableLocationTracking'] as bool? ?? false,
      subscribedCategories: List<String>.from(map['subscribedCategories'] as List? ?? []),
    );
  }

  bool get isAdmin => role == UserRole.admin;
  bool get isResponder => role == UserRole.responder;

  static UserRole _parseRole(String? role) {
    switch (role) {
      case 'admin':
        return UserRole.admin;
      case 'responder':
        return UserRole.responder;
      default:
        return UserRole.user;
    }
  }

  static UserLanguage _parseLanguage(String? lang) {
    switch (lang) {
      case 'ku':
        return UserLanguage.ku;
      case 'ar':
        return UserLanguage.ar;
      default:
        return UserLanguage.en;
    }
  }
}
