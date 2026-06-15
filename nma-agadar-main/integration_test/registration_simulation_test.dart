// AGADER — Registration Form Simulation
// Research Demonstration: simulates a real user filling out the sign-up form.
//
// How to run (on a connected device or emulator):
//   flutter test integration_test/registration_simulation_test.dart
//
// To record the screen while running:
//   Android emulator: use the screen-record button in the AVD toolbar.
//   Physical device:  adb shell screenrecord /sdcard/demo.mp4
//                     stop with Ctrl+C, then: adb pull /sdcard/demo.mp4

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:nma/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('AGADER Registration Form — Research Simulation', () {
    // ── Scenario 1 ────────────────────────────────────────────────────────
    // Demonstrate form validation: submitting an empty form shows error
    // messages so the user knows what fields are required.
    testWidgets(
      'Scenario 1 — Validation: empty form shows required-field errors',
      (tester) async {
        app.main();

        // Wait for splash screen to finish and Firebase to initialise
        await tester.pumpAndSettle(const Duration(seconds: 6));

        // Navigate from Login → Sign Up
        await _goToSignup(tester);

        // Attempt to submit with all fields empty
        await _tapCreateAccount(tester);
        await tester.pumpAndSettle();

        // Verify at least the name error appears
        expect(
          find.textContaining('name', findRichText: true, skipOffstage: false),
          findsWidgets,
          reason: 'Name field should show a required-field error',
        );
      },
    );

    // ── Scenario 2 ────────────────────────────────────────────────────────
    // Demonstrate password-mismatch validation.
    testWidgets(
      'Scenario 2 — Validation: mismatched passwords show an error',
      (tester) async {
        app.main();
        await tester.pumpAndSettle(const Duration(seconds: 6));
        await _goToSignup(tester);

        // Fill required text fields with valid values
        await _fillTextField(tester, 0, 'Sara Ali');
        await _fillTextField(tester, 1, 'sara@agader.krd');
        await _fillTextField(tester, 2, 'password123');
        await _fillTextField(tester, 3, 'different999'); // mismatch

        await _tapCreateAccount(tester);
        await tester.pumpAndSettle();

        expect(
          find.textContaining('match', findRichText: true, skipOffstage: false),
          findsWidgets,
          reason: 'Password-mismatch error should be visible',
        );
      },
    );

    // ── Scenario 3 ────────────────────────────────────────────────────────
    // Full happy-path simulation: user fills every field correctly and the
    // form is ready for submission.
    testWidgets(
      'Scenario 3 — Happy path: user fills all fields with valid data',
      (tester) async {
        app.main();
        await tester.pumpAndSettle(const Duration(seconds: 6));
        await _goToSignup(tester);

        // ── Personal details ─────────────────────────────────────────────
        await _fillTextField(tester, 0, 'Ahmad Hassan');
        await tester.pump(const Duration(milliseconds: 500));

        await _fillTextField(tester, 1, 'ahmad.hassan@agader.krd');
        await tester.pump(const Duration(milliseconds: 500));

        await _fillTextField(tester, 2, 'Secure@2025');
        await tester.pump(const Duration(milliseconds: 500));

        await _fillTextField(tester, 3, 'Secure@2025');
        await tester.pump(const Duration(milliseconds: 500));

        // ── Location dropdown ─────────────────────────────────────────────
        // Open the dropdown and pick the first available city
        final dropdown = find.byType(DropdownButton<String>);
        if (dropdown.evaluate().isNotEmpty) {
          await tester.tap(dropdown.first);
          await tester.pumpAndSettle();

          // Select the first enabled item (a city, not a region header)
          final items =
              find.byType(DropdownMenuItem<String>).evaluate().toList();
          for (final item in items) {
            final widget =
                item.widget as DropdownMenuItem<String>;
            if (widget.enabled && widget.value != null) {
              await tester.tap(find.byWidget(widget));
              break;
            }
          }
          await tester.pumpAndSettle();
        }

        // ── Date of birth ─────────────────────────────────────────────────
        final dobFinder = find.byIcon(Icons.calendar_today);
        if (dobFinder.evaluate().isNotEmpty) {
          await tester.tap(dobFinder.first);
          await tester.pumpAndSettle();

          // Confirm the pre-selected date in the date picker
          final okButton = find.text('OK');
          if (okButton.evaluate().isNotEmpty) {
            await tester.tap(okButton.first);
            await tester.pumpAndSettle();
          }
        }

        // ── Language switch demo ──────────────────────────────────────────
        final krdButton = find.text('KRD');
        if (krdButton.evaluate().isNotEmpty) {
          await tester.tap(krdButton.first);
          await tester.pump(const Duration(milliseconds: 800));
          // Switch back to English
          await tester.tap(find.text('ENG').first);
          await tester.pump(const Duration(milliseconds: 500));
        }

        await tester.pumpAndSettle();

        // ── Assertions ───────────────────────────────────────────────────
        expect(find.text('Ahmad Hassan'), findsOneWidget,
            reason: 'Full name should be visible in the form');
        expect(find.text('ahmad.hassan@agader.krd'), findsOneWidget,
            reason: 'Email should be visible in the form');

        // The form is fully filled — tapping Create Account would call
        // Firebase Auth. In a live demo on a real device this completes
        // the registration; in CI the test ends here as evidence the form
        // accepts valid input correctly.
      },
    );
  });
}

// ── Helpers ──────────────────────────────────────────────────────────────────

/// Tap the "Sign Up" link on the Login screen to open the Signup screen.
Future<void> _goToSignup(WidgetTester tester) async {
  // Try both English and Kurdish labels
  for (final label in ['Sign Up', 'خۆتۆمار کردن']) {
    final btn = find.text(label);
    if (btn.evaluate().isNotEmpty) {
      await tester.tap(btn.first);
      await tester.pumpAndSettle();
      return;
    }
  }
  // Fallback: look for a TextButton that contains "Sign"
  final fallback = find.widgetWithText(TextButton, 'Sign Up');
  if (fallback.evaluate().isNotEmpty) {
    await tester.tap(fallback.first);
    await tester.pumpAndSettle();
  }
}

/// Type [text] into the [index]-th TextFormField on the current screen,
/// with a short pause to make the simulation look natural.
Future<void> _fillTextField(
  WidgetTester tester,
  int index,
  String text,
) async {
  final fields = find.byType(TextFormField);
  if (fields.evaluate().length > index) {
    await tester.tap(fields.at(index));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(fields.at(index), text);
    await tester.pump(const Duration(milliseconds: 400));
  }
}

/// Tap the primary "Create Account" / submit button.
Future<void> _tapCreateAccount(WidgetTester tester) async {
  for (final label in ['Create Account', 'دروستکردنی هەژمار']) {
    final btn = find.widgetWithText(ElevatedButton, label);
    if (btn.evaluate().isNotEmpty) {
      await tester.tap(btn.first);
      return;
    }
  }
}
