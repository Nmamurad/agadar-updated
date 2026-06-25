import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user_model.dart';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);

  @override
  String toString() => message;
}

class EmailNotVerifiedException extends AuthException {
  final String email;
  EmailNotVerifiedException(this.email)
      : super('Please verify your email address before signing in.');
}

class GoogleSignInRequiredException extends AuthException {
  final String email;
  GoogleSignInRequiredException(this.email)
      : super('This account uses Google Sign-In.');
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
    String? phone,
    UserRole role = UserRole.user,
    String? location,
    DateTime? dateOfBirth,
    List<FamilyMember> familyMembers = const [],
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
        phone: phone,
        role: role,
        createdAt: DateTime.now(),
        location: location,
        dateOfBirth: dateOfBirth,
        familyMembers: familyMembers,
      );

      await _firestore.collection('users').doc(firebaseUser.uid).set({
        ...appUser.toMap(),
        'signInProvider': 'password',
      });
      debugPrint('✅ User document created in Firestore');

      // Send email verification — user must verify before they can sign in
      await firebaseUser.sendEmailVerification();
      debugPrint('✅ Verification email sent to ${firebaseUser.email}');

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

      // Block unverified accounts — keep them signed in so they can resend
      if (!firebaseUser.emailVerified) {
        throw EmailNotVerifiedException(firebaseUser.email ?? email);
      }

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
      // If wrong password/invalid credential, check Firestore to see if this
      // is a Google-only account (no password set).
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        try {
          final query = await _firestore
              .collection('users')
              .where('email', isEqualTo: email.toLowerCase().trim())
              .limit(1)
              .get();
          if (query.docs.isNotEmpty) {
            final provider =
                query.docs.first.data()['signInProvider'] as String?;
            // If signInProvider is NOT explicitly 'password', the account
            // was created via Google (or is a legacy account without the field).
            // Either way, redirect to Google sign-in.
            if (provider != 'password') {
              throw GoogleSignInRequiredException(email);
            }
          }
        } on GoogleSignInRequiredException {
          rethrow;
        } catch (_) {}
      }
      final errorMessage = _getAuthErrorMessage(e);
      debugPrint('❌ Firebase Auth Error: ${e.code} - $errorMessage');
      throw AuthException(errorMessage);
    } catch (e) {
      if (e is GoogleSignInRequiredException) rethrow;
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

  // Returns true only if Firestore profile has phone, location, and ≥1 family member
  Future<bool> isProfileComplete(String uid) async {
    try {
      final user = await getUserData(uid);
      if (user == null) return false;
      return (user.phone?.isNotEmpty ?? false) &&
          (user.location?.isNotEmpty ?? false) &&
          user.familyMembers.isNotEmpty;
    } catch (_) {
      return true; // network error → don't block the user
    }
  }

  // Patch an existing Firestore user document with profile fields
  Future<void> updateFirestoreProfile(
    String uid, {
    required String phone,
    required String location,
    DateTime? dateOfBirth,
    List<FamilyMember> familyMembers = const [],
  }) async {
    try {
      final data = <String, dynamic>{
        'phone': phone,
        'location': location,
        if (dateOfBirth != null) 'dateOfBirth': dateOfBirth.toIso8601String(),
        'familyMembers': familyMembers.map((m) => m.toMap()).toList(),
      };
      await _firestore.collection('users').doc(uid).set(
        data,
        SetOptions(merge: true),
      );
    } catch (e) {
      throw AuthException('Failed to save profile: $e');
    }
  }

  // Send password reset email — verifies account exists in Firestore first
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      // Confirm the email belongs to a registered app account
      final query = await _firestore
          .collection('users')
          .where('email', isEqualTo: email.toLowerCase().trim())
          .limit(1)
          .get();

      if (query.docs.isEmpty) {
        throw AuthException(
            'No account found with this email address. Please sign up first.');
      }

      await _firebaseAuth.sendPasswordResetEmail(
          email: email.toLowerCase().trim());
    } on AuthException {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_getAuthErrorMessage(e));
    } catch (e) {
      throw AuthException('Failed to send reset email: $e');
    }
  }

  // Sign in with Google — uses popup on web, google_sign_in package on mobile
  Future<AppUser?> signInWithGoogle() async {
    if (kIsWeb) {
      return _signInWithGoogleWeb();
    }
    return _signInWithGoogleMobile();
  }

  Future<AppUser?> _signInWithGoogleWeb() async {
    try {
      final provider = GoogleAuthProvider()..addScope('email');
      final userCredential = await _firebaseAuth.signInWithPopup(provider);
      return _requireExistingAccount(userCredential.user);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'popup-closed-by-user') return null;
      throw AuthException(_getAuthErrorMessage(e));
    } catch (e) {
      throw AuthException('$e');
    }
  }

  // google_sign_in v7 requires initialize() to be called exactly once
  static bool _googleInitialized = false;

  Future<AppUser?> _signInWithGoogleMobile() async {
    try {
      if (!_googleInitialized) {
        try {
          await GoogleSignIn.instance.initialize();
        } catch (_) {}
        _googleInitialized = true;
      }

      final googleUser = await GoogleSignIn.instance.authenticate();
      final idToken = googleUser.authentication.idToken;
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final userCredential = await _firebaseAuth.signInWithCredential(credential);
      return _requireExistingAccount(userCredential.user);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_getAuthErrorMessage(e));
    } catch (e) {
      final msg = e.toString();
      if (msg.contains('canceled') || msg.contains('interrupted') ||
          msg.contains('sign_in_canceled')) {
        return null;
      }
      throw AuthException('$e');
    }
  }

  // Verifies the Firebase user is legitimate and has an existing Firestore profile.
  // If not → signs out and rejects with a clear message.
  Future<AppUser?> _requireExistingAccount(User? firebaseUser) async {
    if (firebaseUser == null) return null;

    // If the account has an email it must be verified by the provider.
    // Google always sets emailVerified = true; this blocks any edge-case
    // where an unverified email could bypass the security gate.
    if (firebaseUser.email != null && !firebaseUser.emailVerified) {
      await _firebaseAuth.signOut();
      throw EmailNotVerifiedException(firebaseUser.email!);
    }

    final userData = await getUserData(firebaseUser.uid);
    if (userData != null) {
      // Mark this doc as Google-authenticated so email/password login
      // can detect and redirect to Google sign-in automatically.
      _firestore.collection('users').doc(firebaseUser.uid).set(
        {'signInProvider': 'google.com'},
        SetOptions(merge: true),
      ).catchError((_) {});
      return userData;
    }
    // No app account found — sign out of Firebase Auth and reject
    await _firebaseAuth.signOut();
    throw AuthException(
        'No account found for this ${firebaseUser.email ?? "identity"}. '
        'Please sign up with email and password first.');
  }

  // Start phone verification — fires onCodeSent when SMS is dispatched
  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required void Function(String verificationId) onCodeSent,
    required void Function(String error) onFailed,
    void Function(AppUser? user)? onAutoVerified,
  }) async {
    try {
      await _firebaseAuth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) async {
          try {
            final uc = await _firebaseAuth.signInWithCredential(credential);
            if (uc.user != null && onAutoVerified != null) {
              try {
                final appUser = await _requireExistingAccount(uc.user);
                onAutoVerified(appUser);
              } catch (e) {
                onFailed(e.toString());
              }
            }
          } catch (e) {
            debugPrint('Auto-verification error: $e');
          }
        },
        verificationFailed: (FirebaseAuthException e) => onFailed(_getAuthErrorMessage(e)),
        codeSent: (String verificationId, int? _) => onCodeSent(verificationId),
        codeAutoRetrievalTimeout: (_) {},
      );
    } on FirebaseAuthException catch (e) {
      onFailed(_getAuthErrorMessage(e));
    } catch (e) {
      onFailed('Phone verification failed: $e');
    }
  }

  // Sign in with OTP code
  Future<AppUser?> signInWithPhoneOTP({
    required String verificationId,
    required String smsCode,
  }) async {
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );
      final userCredential = await _firebaseAuth.signInWithCredential(credential);
      return _requireExistingAccount(userCredential.user);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_getAuthErrorMessage(e));
    } catch (e) {
      throw AuthException('$e');
    }
  }

  // Returns true if this user has never been welcomed (first login)
  Future<bool> isFirstLogin(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (!doc.exists) return false;
      return !(doc.data()?['hasBeenWelcomed'] as bool? ?? false);
    } catch (_) {
      return false;
    }
  }

  // Marks the user as welcomed and queues a welcome email via Firestore mail collection
  Future<void> markWelcomed(String uid, String email, String displayName) async {
    try {
      await _firestore.collection('users').doc(uid).set(
        {'hasBeenWelcomed': true},
        SetOptions(merge: true),
      );
      // Queue welcome email (requires Firebase "Trigger Email" Extension)
      await _firestore.collection('mail').add({
        'to': email,
        'message': {
          'subject': 'Welcome to Agadar — Emergency Alert System for Kurdistan',
          'html': _welcomeEmailHtml(displayName),
        },
      });
    } catch (e) {
      debugPrint('⚠️ Welcome email queuing failed (Firebase Email Extension may not be installed): $e');
    }
  }

  String _welcomeEmailHtml(String displayName) => '''
<div style="font-family:Arial,sans-serif;max-width:560px;margin:0 auto;padding:24px;border:1px solid #eee;border-radius:12px;">
  <div style="text-align:center;background:linear-gradient(135deg,#FF3C00,#FFB300);padding:32px 24px;border-radius:10px;margin-bottom:24px;">
    <h1 style="color:#fff;margin:0;font-size:30px;letter-spacing:3px;">AGADAR</h1>
    <p style="color:rgba(255,255,255,0.85);margin:6px 0 0;font-size:13px;">— Emergency Alert System for Kurdistan —</p>
  </div>
  <h2 style="color:#E65100;margin:0 0 12px;">Welcome, $displayName!</h2>
  <p style="color:#444;font-size:15px;line-height:1.7;margin:0 0 20px;">
    Your <strong>Agadar</strong> account is now active. You will be among the first to know about any emergency situation across Kurdistan — earthquakes, floods, fires, and more.
  </p>
  <table style="width:100%;border-collapse:collapse;margin-bottom:20px;">
    <tr><td style="padding:10px 0;border-bottom:1px solid #f0f0f0;font-size:14px;color:#555;">🔔 <strong>Real-time alerts</strong> for emergencies in your area</td></tr>
    <tr><td style="padding:10px 0;border-bottom:1px solid #f0f0f0;font-size:14px;color:#555;">📍 <strong>Safe zone</strong> locations near you</td></tr>
    <tr><td style="padding:10px 0;border-bottom:1px solid #f0f0f0;font-size:14px;color:#555;">✅ <strong>Check-in safe</strong> with family and friends</td></tr>
    <tr><td style="padding:10px 0;font-size:14px;color:#555;">📖 <strong>Disaster preparedness</strong> guides — available offline</td></tr>
  </table>
  <p style="color:#888;font-size:13px;">Stay safe and stay prepared. The Agadar team is here for you.</p>
  <hr style="border:none;border-top:1px solid #eee;margin:20px 0;"/>
  <p style="color:#bbb;font-size:12px;text-align:center;">© 2024 Agadar · Emergency Alert System for Kurdistan</p>
</div>
''';

  // Resend email verification to the currently signed-in (unverified) user
  Future<void> resendEmailVerification() async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user != null && !user.emailVerified) {
        await user.sendEmailVerification();
      }
    } on FirebaseAuthException catch (e) {
      throw AuthException(_getAuthErrorMessage(e));
    } catch (e) {
      throw AuthException('Failed to resend verification email: $e');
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
