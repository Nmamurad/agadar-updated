// AGADER — Signup Form Widget-Level Simulation
// Runs WITHOUT a device or emulator:  flutter test test/signup_form_simulation_test.dart
//
// This test wraps SignupScreen directly (bypassing Firebase splash / auth)
// and simulates every user interaction with the registration form.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:nma/screens/signup_screen.dart';
import 'package:nma/services/language_service.dart';
import 'package:nma/services/auth_service.dart';
import 'package:nma/providers/user_provider.dart';

// ---------------------------------------------------------------------------
// Minimal stub so the widget can read UserProvider without hitting Firebase.
// Passes a real AuthService (its authStateChanges stream silently errors when
// Firebase is not initialised, which is caught by UserProvider's onError
// handler and does not crash the test).
// ---------------------------------------------------------------------------
class _FakeUserProvider extends UserProvider {
  _FakeUserProvider() : super(authService: AuthService());

  @override
  Future<void> initializeUser() async {}
}

// ---------------------------------------------------------------------------
// Helper: pumps SignupScreen wrapped in the providers it needs
// ---------------------------------------------------------------------------
Widget _buildTestApp() {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<LanguageService>(
        create: (_) => LanguageService(),
      ),
      ChangeNotifierProvider<UserProvider>(
        create: (_) => _FakeUserProvider(),
      ),
    ],
    child: const MaterialApp(
      home: SignupScreen(),
    ),
  );
}

void main() {
  group('AGADER — Signup Form Simulation (widget tests)', () {
    // ── Test 1 ──────────────────────────────────────────────────────────
    testWidgets('1. Signup screen renders all form fields', (tester) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Title and subtitle present
      expect(find.text('Create Account'), findsWidgets);
      expect(find.text('Join AGADER today'), findsOneWidget);

      // Four TextFormFields: name, email, password, confirm password
      expect(find.byType(TextFormField), findsNWidgets(4));

      // Language toggle buttons
      expect(find.text('ENG'), findsOneWidget);
      expect(find.text('KRD'), findsOneWidget);

      debugPrint('✅ Test 1 passed — all fields rendered');
    });

    // ── Test 2 ──────────────────────────────────────────────────────────
    testWidgets('2. Empty submit shows required-field validation errors',
        (tester) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Tap Create Account without filling anything
      await tester.tap(
          find.widgetWithText(ElevatedButton, 'Create Account').first);
      await tester.pump();

      // Name error
      expect(find.text('Please enter your name'), findsOneWidget);

      debugPrint('✅ Test 2 passed — validation errors shown on empty submit');
    });

    // ── Test 3 ──────────────────────────────────────────────────────────
    testWidgets('3. Password too short shows min-length error', (tester) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), 'Test User');
      await tester.enterText(
          find.byType(TextFormField).at(1), 'test@agader.krd');
      await tester.enterText(find.byType(TextFormField).at(2), 'abc'); // too short
      await tester.enterText(find.byType(TextFormField).at(3), 'abc');
      await tester.pump();

      await tester.tap(
          find.widgetWithText(ElevatedButton, 'Create Account').first);
      await tester.pump();

      expect(find.text('Minimum 6 characters'), findsOneWidget);

      debugPrint('✅ Test 3 passed — short-password error shown');
    });

    // ── Test 4 ──────────────────────────────────────────────────────────
    testWidgets('4. All fields filled correctly — form passes validation',
        (tester) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Full Name
      await tester.enterText(
          find.byType(TextFormField).at(0), 'Ahmad Hassan');
      await tester.pump(const Duration(milliseconds: 300));

      // Email
      await tester.enterText(
          find.byType(TextFormField).at(1), 'ahmad@agader.krd');
      await tester.pump(const Duration(milliseconds: 300));

      // Password
      await tester.enterText(
          find.byType(TextFormField).at(2), 'Secure@2025');
      await tester.pump(const Duration(milliseconds: 300));

      // Confirm password (matching)
      await tester.enterText(
          find.byType(TextFormField).at(3), 'Secure@2025');
      await tester.pump(const Duration(milliseconds: 300));

      // Verify values are displayed
      expect(find.text('Ahmad Hassan'), findsOneWidget);
      expect(find.text('ahmad@agader.krd'), findsOneWidget);

      // Submit — no validation errors expected (Firebase call is not made
      // because no location is selected yet; the snackbar catches that)
      await tester.tap(
          find.widgetWithText(ElevatedButton, 'Create Account').first);
      await tester.pump();

      // No field-level validation errors
      expect(find.text('Please enter your name'), findsNothing);
      expect(find.text('Minimum 6 characters'), findsNothing);

      debugPrint('✅ Test 4 passed — form accepts valid input');
    });

    // ── Test 5 ──────────────────────────────────────────────────────────
    testWidgets('5. Language switch — form labels change to Kurdish',
        (tester) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Confirm English label present
      expect(find.text('Create Account'), findsWidgets);

      // Switch to Kurdish
      await tester.tap(find.text('KRD'));
      await tester.pumpAndSettle();

      // Kurdish title should appear
      expect(find.text('دروستکردنی هەژمار'), findsWidgets);

      // Switch back to English
      await tester.tap(find.text('ENG'));
      await tester.pumpAndSettle();

      expect(find.text('Create Account'), findsWidgets);

      debugPrint('✅ Test 5 passed — bilingual language switch works');
    });
  });
}
