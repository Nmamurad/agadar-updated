import 'dart:async';

import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

class UserProvider extends ChangeNotifier {
  final AuthService _authService;
  StreamSubscription<AppUser?>? _authStateSubscription;

  AppUser? _currentUser;
  bool _isLoading = false;
  String? _error;

  UserProvider({required AuthService authService}) : _authService = authService {
    _authStateSubscription = _authService.authStateChanges.listen(
      (appUser) {
        _currentUser = appUser;
        _error = null;
        notifyListeners();
      },
      onError: (Object e) {
        _error = 'Failed to sync auth state: $e';
        debugPrint(_error);
        notifyListeners();
      },
    );
  }

  // Getters
  AppUser? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _currentUser != null;

  Future<void> initializeUser() async {
    _isLoading = true;
    notifyListeners();

    try {
      final firebaseUser = _authService.currentUser;
      if (firebaseUser != null) {
        // Always read from Firestore so phone/location/DOB/familyMembers are loaded
        final appUser = await _authService.getUserData(firebaseUser.uid);
        _currentUser = appUser ??
            AppUser(
              uid: firebaseUser.uid,
              email: firebaseUser.email ?? '',
              displayName: firebaseUser.displayName,
              photoUrl: firebaseUser.photoURL,
              role: UserRole.user,
              createdAt:
                  firebaseUser.metadata.creationTime ?? DateTime.now(),
              lastLogin: firebaseUser.metadata.lastSignInTime,
            );
      }
    } catch (e) {
      _error = 'Failed to initialize user: $e';
      debugPrint(_error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateUserProfile({
    String? displayName,
    String? photoUrl,
    String? phone,
    bool? enableLocationTracking,
    UserLanguage? language,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      if (_currentUser != null) {
        _currentUser = AppUser(
          uid: _currentUser!.uid,
          email: _currentUser!.email,
          displayName: displayName ?? _currentUser!.displayName,
          phone: phone ?? _currentUser!.phone,
          photoUrl: photoUrl ?? _currentUser!.photoUrl,
          role: _currentUser!.role,
          createdAt: _currentUser!.createdAt,
          lastLogin: DateTime.now(),
          location: _currentUser!.location,
          dateOfBirth: _currentUser!.dateOfBirth,
          latitude: _currentUser!.latitude,
          longitude: _currentUser!.longitude,
          isVerified: _currentUser!.isVerified,
          receiveNotifications: _currentUser!.receiveNotifications,
          language: language ?? _currentUser!.language,
          enableLocationTracking: enableLocationTracking ?? _currentUser!.enableLocationTracking,
          subscribedCategories: _currentUser!.subscribedCategories,
        );
        notifyListeners();
      }
    } catch (e) {
      _error = 'Failed to update profile: $e';
      debugPrint(_error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateNotificationPreferences(bool enabled) async {
    try {
      if (_currentUser != null) {
        _currentUser = AppUser(
          uid: _currentUser!.uid,
          email: _currentUser!.email,
          displayName: _currentUser!.displayName,
          phone: _currentUser!.phone,
          photoUrl: _currentUser!.photoUrl,
          role: _currentUser!.role,
          createdAt: _currentUser!.createdAt,
          lastLogin: DateTime.now(),
          location: _currentUser!.location,
          dateOfBirth: _currentUser!.dateOfBirth,
          latitude: _currentUser!.latitude,
          longitude: _currentUser!.longitude,
          isVerified: _currentUser!.isVerified,
          receiveNotifications: enabled,
          language: _currentUser!.language,
          enableLocationTracking: _currentUser!.enableLocationTracking,
          subscribedCategories: _currentUser!.subscribedCategories,
        );
        notifyListeners();
      }
    } catch (e) {
      _error = 'Failed to update preferences: $e';
      debugPrint(_error);
    }
  }

  Future<void> updateSubscribedCategories(List<String> categories) async {
    try {
      if (_currentUser != null) {
        _currentUser = AppUser(
          uid: _currentUser!.uid,
          email: _currentUser!.email,
          displayName: _currentUser!.displayName,
          phone: _currentUser!.phone,
          photoUrl: _currentUser!.photoUrl,
          role: _currentUser!.role,
          createdAt: _currentUser!.createdAt,
          lastLogin: DateTime.now(),
          location: _currentUser!.location,
          dateOfBirth: _currentUser!.dateOfBirth,
          latitude: _currentUser!.latitude,
          longitude: _currentUser!.longitude,
          isVerified: _currentUser!.isVerified,
          receiveNotifications: _currentUser!.receiveNotifications,
          language: _currentUser!.language,
          enableLocationTracking: _currentUser!.enableLocationTracking,
          subscribedCategories: categories,
        );
        notifyListeners();
      }
    } catch (e) {
      _error = 'Failed to update categories: $e';
      debugPrint(_error);
    }
  }

  void logout() {
    _authService.signOut();
    _currentUser = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _authStateSubscription?.cancel();
    super.dispose();
  }
}
