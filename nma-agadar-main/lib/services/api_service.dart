import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ApiService {
  static const String _baseUrl = 'http://192.168.1.4:8000/v1';

  ApiService();

  Future<Map<String, String>> get _headers async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      debugPrint('⚠️ No logged in user — no token sent');
      return {'Content-Type': 'application/json'};
    }
    final token = await user.getIdToken();
    debugPrint('✅ Token acquired for: ${user.email}');
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  // ===== ALERTS =====
  Future<List<dynamic>> getAlerts({
    double? latitude,
    double? longitude,
    double? radiusKm,
    String? category,
    String? severity,
  }) async {
    try {
      final params = <String, String>{};
      if (latitude != null) params['latitude'] = latitude.toString();
      if (longitude != null) params['longitude'] = longitude.toString();
      if (radiusKm != null) params['radius_km'] = radiusKm.toString();
      if (category != null) params['category'] = category;
      if (severity != null) params['severity'] = severity;

      final uri = Uri.parse('$_baseUrl/alerts').replace(queryParameters: params);
      debugPrint('🔄 GET $uri');

      final response = await http
          .get(uri, headers: await _headers)
          .timeout(const Duration(seconds: 6));
      debugPrint('📡 Alerts response: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final alerts = data['alerts'];
        return alerts is List ? alerts : [];
      } else {
        debugPrint('❌ Alerts error: ${response.statusCode} — falling back to Firestore');
        return _getAlertsFromFirestore(category: category, severity: severity);
      }
    } catch (e) {
      debugPrint('❌ getAlerts exception: $e — falling back to Firestore');
      return _getAlertsFromFirestore(category: category, severity: severity);
    }
  }

  Future<List<Map<String, dynamic>>> _getAlertsFromFirestore({
    String? category,
    String? severity,
  }) async {
    try {
      Query<Map<String, dynamic>> query =
          FirebaseFirestore.instance.collection('alerts');
      if (category != null) query = query.where('category', isEqualTo: category);
      if (severity != null) query = query.where('severity', isEqualTo: severity);

      final snapshot = await query
          .orderBy('timestamp', descending: true)
          .limit(50)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return _normaliseAlertDoc(doc.id, data);
      }).toList();
    } catch (e) {
      debugPrint('❌ _getAlertsFromFirestore: $e');
      return [];
    }
  }

  Map<String, dynamic> _normaliseAlertDoc(String id, Map<String, dynamic> data) {
    final ts = data['timestamp'];
    String timestamp;
    if (ts is Timestamp) {
      timestamp = ts.toDate().toIso8601String();
    } else if (ts is String) {
      timestamp = ts;
    } else {
      timestamp = DateTime.now().toIso8601String();
    }

    final expiry = data['expiryTime'];
    String? expiryTime;
    if (expiry is Timestamp) {
      expiryTime = expiry.toDate().toIso8601String();
    } else if (expiry is String) {
      expiryTime = expiry;
    }

    return {
      'id': id,
      'title': data['title'] ?? 'Untitled Alert',
      'description': data['description'] ?? '',
      'category': data['category'] ?? 'other',
      'severity': data['severity'] ?? 'medium',
      'status': data['status'] ?? 'active',
      'timestamp': timestamp,
      'expiryTime': expiryTime,
      'latitude': (data['latitude'] as num?)?.toDouble() ?? 0.0,
      'longitude': (data['longitude'] as num?)?.toDouble() ?? 0.0,
      'radiusKm': (data['radiusKm'] as num?)?.toDouble() ?? 5.0,
      'affectedPeople': data['affectedPeople'] as int? ?? 0,
      'sourceAgency': data['sourceAgency'] ?? 'AGADER',
      'tags': List<String>.from(data['tags'] as List? ?? []),
      'isVerified': data['isVerified'] as bool? ?? false,
      'imageUrl': data['imageUrl'] as String?,
    };
  }

  Future<dynamic> getAlertById(String alertId) async {
    try {
      final response = await http
          .get(Uri.parse('$_baseUrl/alerts/$alertId'), headers: await _headers)
          .timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) {
        return jsonDecode(response.body)['alert'];
      }
    } catch (_) {}
    // Firestore fallback
    try {
      final doc = await FirebaseFirestore.instance
          .collection('alerts')
          .doc(alertId)
          .get();
      if (doc.exists) return _normaliseAlertDoc(doc.id, doc.data()!);
    } catch (e) {
      debugPrint('❌ getAlertById (Firestore): $e');
    }
    throw Exception('Alert not found: $alertId');
  }

  Future<dynamic> createAlert(Map<String, dynamic> alertData) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/alerts'),
        headers: await _headers,
        body: jsonEncode(alertData),
      );
      if (response.statusCode == 201) {
        return jsonDecode(response.body)['alert'];
      }
    } catch (_) {}
    // Firestore fallback
    try {
      final ref = await FirebaseFirestore.instance.collection('alerts').add({
        ...alertData,
        'timestamp': FieldValue.serverTimestamp(),
      });
      return {'id': ref.id, ...alertData};
    } catch (e) {
      debugPrint('❌ createAlert (Firestore): $e');
      rethrow;
    }
  }

  // ===== SOS & CROWD REPORTS (always Firestore) =====
  Future<void> submitSos({
    required String userId,
    required double latitude,
    required double longitude,
    String? emergencyType,
    String? emergencyNumber,
    List<String>? contacts,
  }) async {
    try {
      final doc = FirebaseFirestore.instance.collection('sos').doc();
      await doc.set({
        'userId': userId,
        'latitude': latitude,
        'longitude': longitude,
        'emergencyType': emergencyType,
        'emergencyNumber': emergencyNumber,
        'contacts': contacts ?? [],
        'timestamp': FieldValue.serverTimestamp(),
      });
      debugPrint('✅ SOS submitted to Firestore');
    } catch (e) {
      debugPrint('❌ submitSos: $e');
      rethrow;
    }
  }

  Future<void> submitEmergencySos({
    required String userId,
    required String emergencyType,
    required String emergencyNumber,
    required double latitude,
    required double longitude,
    List<String>? contacts,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$_baseUrl/sos'),
            headers: await _headers,
            body: jsonEncode({
              'userId': userId,
              'emergencyType': emergencyType,
              'emergencyNumber': emergencyNumber,
              'latitude': latitude,
              'longitude': longitude,
              'contacts': contacts ?? [],
            }),
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        debugPrint('✅ Emergency SOS broadcast through backend');
        return;
      }

      throw Exception('SOS broadcast failed: ${response.statusCode}');
    } catch (e) {
      debugPrint('❌ submitEmergencySos: $e');
      rethrow;
    }
  }

  Future<String?> submitReport(Map<String, dynamic> reportData) async {
    try {
      final ref = await FirebaseFirestore.instance.collection('crowd_reports').add({
        ...reportData,
        'approved': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return ref.id;
    } catch (e) {
      debugPrint('❌ submitReport: $e');
      return null;
    }
  }

  // ===== EMERGENCY CONTACTS =====
  Future<List<dynamic>> getEmergencyContacts() async {
    try {
      final response = await http
          .get(Uri.parse('$_baseUrl/emergency-contacts'), headers: await _headers)
          .timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['contacts'] as List? ?? [];
      }
    } catch (_) {}
    // Firestore fallback
    try {
      final snapshot =
          await FirebaseFirestore.instance.collection('emergencyContacts').get();
      return snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
    } catch (e) {
      debugPrint('❌ getEmergencyContacts (Firestore): $e');
      return [];
    }
  }

  Future<dynamic> addEmergencyContact(Map<String, dynamic> contactData) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/emergency-contacts'),
        headers: await _headers,
        body: jsonEncode(contactData),
      );
      if (response.statusCode == 201) {
        return jsonDecode(response.body)['contact'];
      }
    } catch (_) {}
    try {
      final ref = await FirebaseFirestore.instance
          .collection('emergencyContacts')
          .add(contactData);
      return {'id': ref.id, ...contactData};
    } catch (e) {
      debugPrint('❌ addEmergencyContact (Firestore): $e');
      rethrow;
    }
  }

  // ===== NOTIFICATIONS =====
  Future<List<dynamic>> getNotifications() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return [];

    try {
      final response = await http
          .get(Uri.parse('$_baseUrl/notifications'), headers: await _headers)
          .timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['notifications'] as List? ?? [];
      }
    } catch (_) {}
    // Firestore fallback
    return _getNotificationsFromFirestore(user.uid);
  }

  Future<List<Map<String, dynamic>>> _getNotificationsFromFirestore(
      String uid) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: uid)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        final createdAt = data['createdAt'];
        final readAt = data['readAt'];
        return {
          'id': doc.id,
          'userId': data['userId'] ?? uid,
          'title': data['title'] ?? 'Notification',
          'body': data['body'] ?? data['message'] ?? '',
          'type': data['type'] ?? 'alert',
          'data': data['data'],
          'createdAt': createdAt is Timestamp
              ? createdAt.toDate().toIso8601String()
              : createdAt?.toString() ?? DateTime.now().toIso8601String(),
          'readAt': readAt is Timestamp
              ? readAt.toDate().toIso8601String()
              : readAt?.toString(),
          'relatedAlertId': data['relatedAlertId'],
          'isPinned': data['isPinned'] as bool? ?? false,
          'isRead': data['isRead'] as bool? ?? data['readAt'] != null,
        };
      }).toList();
    } catch (e) {
      debugPrint('❌ _getNotificationsFromFirestore: $e');
      return [];
    }
  }

  Future<void> markNotificationAsRead(String notificationId) async {
    try {
      final response = await http
          .patch(
            Uri.parse('$_baseUrl/notifications/$notificationId/read'),
            headers: await _headers,
          )
          .timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) return;
    } catch (_) {}
    // Firestore fallback
    try {
      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(notificationId)
          .update({'isRead': true, 'readAt': FieldValue.serverTimestamp()});
    } catch (e) {
      debugPrint('❌ markNotificationAsRead (Firestore): $e');
    }
  }

  // ===== USERS =====
  Future<void> registerFcmToken(String token) async {
    try {
      await http
          .post(
            Uri.parse('$_baseUrl/users/me/fcm-token'),
            headers: await _headers,
            body: jsonEncode({'token': token}),
          )
          .timeout(const Duration(seconds: 6));
      debugPrint('✅ FCM token registered');
    } catch (e) {
      debugPrint('❌ registerFcmToken: $e');
      // Store token in Firestore user document as fallback
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'fcmTokens': FieldValue.arrayUnion([token]),
        }, SetOptions(merge: true));
      }
    }
  }

  Future<void> removeFcmToken(String token) async {
    try {
      await http
          .delete(
            Uri.parse('$_baseUrl/users/me/fcm-token'),
            headers: await _headers,
            body: jsonEncode({'token': token}),
          )
          .timeout(const Duration(seconds: 6));
    } catch (e) {
      debugPrint('❌ removeFcmToken: $e');
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'fcmTokens': FieldValue.arrayRemove([token]),
        }, SetOptions(merge: true));
      }
    }
  }

  // ===== STATISTICS =====
  Future<dynamic> getAlertStatistics({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final params = {
        'start_date': startDate.toIso8601String(),
        'end_date': endDate.toIso8601String(),
      };
      final response = await http
          .get(
            Uri.parse('$_baseUrl/statistics').replace(queryParameters: params),
            headers: await _headers,
          )
          .timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) return jsonDecode(response.body);
    } catch (_) {}
    // Firestore fallback: count by category
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('alerts')
          .where('timestamp',
              isGreaterThanOrEqualTo: startDate.toIso8601String())
          .where('timestamp',
              isLessThanOrEqualTo: endDate.toIso8601String())
          .get();
      final byCat = <String, int>{};
      for (final doc in snapshot.docs) {
        final cat = doc.data()['category'] as String? ?? 'other';
        byCat[cat] = (byCat[cat] ?? 0) + 1;
      }
      return {'total': snapshot.size, 'by_category': byCat};
    } catch (e) {
      debugPrint('❌ getAlertStatistics (Firestore): $e');
      rethrow;
    }
  }

  // ===== SAFE ZONES =====
  Future<List<Map<String, dynamic>>> getSafeZones() async {
    try {
      final snapshot =
          await FirebaseFirestore.instance.collection('safeZones').get();
      if (snapshot.docs.isNotEmpty) {
        return snapshot.docs
            .map((doc) => {'id': doc.id, ...doc.data()})
            .toList();
      }
    } catch (e) {
      debugPrint('❌ getSafeZones: $e');
    }
    // Seed defaults if collection is empty or missing
    return _seedAndReturnDefaultSafeZones();
  }

  Future<List<Map<String, dynamic>>> _seedAndReturnDefaultSafeZones() async {
    const defaults = [
      {
        'name': 'Democratic Party Hospital',
        'category': 'Hospital',
        'address': '123 Main Street, Erbil',
        'phone': '122',
        'lat': 36.1911,
        'lng': 44.0092,
      },
      {
        'name': 'Central Police Station',
        'category': 'Police',
        'address': '456 Safety Avenue, Erbil',
        'phone': '104',
        'lat': 36.1938,
        'lng': 44.0067,
      },
      {
        'name': 'Community Shelter',
        'category': 'Shelter',
        'address': '789 Protection Road, Erbil',
        'phone': '115',
        'lat': 36.1886,
        'lng': 44.0135,
      },
      {
        'name': 'Fire Station 1',
        'category': 'Fire',
        'address': '321 Emergency Lane, Erbil',
        'phone': '115',
        'lat': 36.1865,
        'lng': 44.0023,
      },
    ];
    // Write to Firestore so admins can edit them later
    try {
      final batch = FirebaseFirestore.instance.batch();
      for (final zone in defaults) {
        final ref = FirebaseFirestore.instance.collection('safeZones').doc();
        batch.set(ref, zone);
      }
      await batch.commit();
      debugPrint('✅ Seeded default safe zones to Firestore');
    } catch (e) {
      debugPrint('⚠️ Could not seed safe zones: $e');
    }
    return List<Map<String, dynamic>>.from(defaults);
  }

  // ===== KURDISTAN LIVE OVERVIEW (weather / fires / earthquakes) =====
  Future<Map<String, dynamic>> getKurdistanOverview() async {
    try {
      final uri = Uri.parse('$_baseUrl/kurdistan/overview');
      debugPrint('🔄 GET $uri');

      final response = await http
          .get(uri, headers: await _headers)
          .timeout(const Duration(seconds: 10));
      debugPrint('📡 Kurdistan overview response: ${response.statusCode}');

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      debugPrint('❌ Kurdistan overview error: ${response.statusCode}');
      return {
        'weather': [],
        'fires': [],
        'earthquakes': [],
        'firesEnabled': false,
        'error': 'http_${response.statusCode}',
      };
    } catch (e) {
      debugPrint('❌ getKurdistanOverview exception: $e');
      return {
        'weather': [],
        'fires': [],
        'earthquakes': [],
        'firesEnabled': false,
        'error': e.toString(),
      };
    }
  }

  // ===== HEALTH CHECK =====
  Future<bool> healthCheck() async {
    try {
      final response = await http
          .get(Uri.parse('$_baseUrl/health'))
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('❌ healthCheck: $e');
      return false;
    }
  }
}
