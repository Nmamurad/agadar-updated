import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nma/main.dart';
import 'package:nma/services/api_service.dart';

void main() {
  testWidgets('App shows splash branding on startup', (WidgetTester tester) async {
    await tester.pumpWidget(MyApp(apiService: ApiService()));

    expect(find.text('AGADER'), findsOneWidget);
    expect(find.text('Smart Emergency Alerts for Kurdistan'), findsOneWidget);

    // Dispose the widget tree first so delayed callbacks no-op on unmounted state.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    // Advance past splash delay so the scheduled timer is consumed in test mode.
    await tester.pump(const Duration(seconds: 6));
  });
}
