import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);

  @override
  String toString() => message;
}

class AuthService {
  static final AuthService _instance = AuthService._internal();

  factory AuthService() {
    return _instance;
  }

  AuthService._internal();

  FirebaseAuth get _firebaseAuth {
    try {
      return FirebaseAuth.instance;
    } catch (e) {
      throw AuthException('Authentication service is not available. Firebase is not initialized.');
    }
  }

  FirebaseFirestore get _firestore {
    try {
      return FirebaseFirestore.instance;
    } catch (e) {
      throw AuthException('Database service is not available. Firebase is not initialized.');
    }
  }

  // Get current user stream
  Stream<AppUser?> get authStateChanges {
    return _firebaseAuth.authStateChanges().asyncMap((User? user) async {
      if (user == null) return null;
      return await getUserData(user.uid);
    });
  }

  // Sign up with email and password
  Future<AppUser?> signUp({
    required String email,
    required String password,
    required String displayName,
    UserRole role = UserRole.user,
    String? location,
    DateTime? dateOfBirth,
  }) async {
    try {
      debugPrint('📝 Starting sign up for: $email');
      
      UserCredential userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final User? firebaseUser = userCredential.user;
      if (firebaseUser == null) throw Exception('User creation failed');

      debugPrint('✅ Firebase user created: ${firebaseUser.uid}');

      // Update display name
      await firebaseUser.updateDisplayName(displayName);

      // Create user document in Firestore
      final appUser = AppUser(
        uid: firebaseUser.uid,
        email: email,
        displayName: displayName,
        role: role,
        createdAt: DateTime.now(),
        location: location,
        dateOfBirth: dateOfBirth,
      );

      await _firestore.collection('users').doc(firebaseUser.uid).set(appUser.toMap());

      debugPrint('✅ User document created in Firestore');
      return appUser;
    } on FirebaseAuthException catch (e) {
      String errorMessage = _getAuthErrorMessage(e);
      debugPrint('❌ Firebase Auth Error: ${e.code} - $errorMessage');
      debugPrint('❌ Full exception: $e');
      throw AuthException(errorMessage);
    } catch (e) {
      debugPrint('❌ Signup error: $e');
      throw AuthException('Sign up failed: $e');
    }
  }

  // Sign in with email and password
  Future<AppUser?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      UserCredential userCredential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final User? firebaseUser = userCredential.user;
      if (firebaseUser == null) throw Exception('Sign in failed');

      // Try to get user data from Firestore
      try {
        final userData = await getUserData(firebaseUser.uid);
        if (userData != null) {
          debugPrint('✅ User data found in Firestore: ${userData.email}');
          return userData;
        }
      } catch (e) {
        debugPrint('⚠️ Error fetching Firestore data: $e');
      }

      // Fallback: Create a basic user object if Firestore fetch fails
      // This happens when signup is successful but Firestore sync is delayed
      final fallbackUser = AppUser(
        uid: firebaseUser.uid,
        email: firebaseUser.email ?? email,
        displayName: firebaseUser.displayName ?? 'User',
        role: UserRole.user,
        createdAt: DateTime.now(),
      );
      debugPrint('✅ Created fallback user from Firebase Auth');
      return fallbackUser;
    } on FirebaseAuthException catch (e) {
      String errorMessage = _getAuthErrorMessage(e);
      debugPrint('❌ Firebase Auth Error: ${e.code} - $errorMessage');
      throw AuthException(errorMessage);
    } catch (e) {
      debugPrint('❌ Sign in error: $e');
      throw AuthException('Sign in failed: $e');
    }
  }

  // Get current user data
  Future<AppUser?> getUserData(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (!doc.exists) return null;
      return AppUser.fromMap(doc.data() as Map<String, dynamic>);
    } catch (e) {
      throw Exception('Error fetching user data: $e');
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _firebaseAuth.signOut();
    } catch (e) {
      throw AuthException('Sign out failed: $e');
    }
  }

  // Get current user (synchronous, may be null)
  User? get currentUser {
    try {
      return _firebaseAuth.currentUser;
    } catch (e) {
      debugPrint('⚠️ Current user unavailable: $e');
      return null;
    }
  }

  // Handle Firebase auth exceptions
  String _getAuthErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'weak-password':
        return 'The password provided is too weak. Use at least 6 characters.';
      case 'email-already-in-use':
        return 'The account already exists for that email.';
      case 'invalid-email':
        return 'The email address is not valid.';
      case 'operation-not-allowed':
        return 'Operation is not allowed. Please try again later.';
      case 'user-disabled':
        return 'The user account has been disabled.';
      case 'user-not-found':
        return 'No user found for that email.';
      case 'wrong-password':
        return 'Wrong password provided for that user.';
      case 'invalid-credential':
        return 'Invalid email or password.';
      case 'configuration-not-found':
        return 'Firebase is not properly configured. Please ensure:\n'
            '1. Google Services file is properly added to your project\n'
            '2. Firebase credentials are correctly configured in firebase_options.dart\n'
            '3. Your Firebase project is set up with Email/Password authentication enabled';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      case 'too-many-requests':
        return 'Too many login attempts. Please try again later.';
      default:
        return e.message ?? 'Authentication failed: ${e.code}. Please try again.';
    }
  }
}
