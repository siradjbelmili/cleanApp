// Smoke test for the real TempClean app.
//
// The default Flutter counter-template test was never updated after the
// counter demo was replaced by the actual app, so it asserted a UI that
// no longer exists ('0'/'1'/Icons.add). This test verifies the real
// startup path instead:
//   TempCleanApp -> SplashScreen -> WelcomeScreen
// when no session is stored on the device.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:start/app.dart';
import 'package:start/screens/splash_screen.dart';
import 'package:start/screens/welcome_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    // No stored session: every flutter_secure_storage read returns null
    // so the splash flow lands on the Welcome screen without network.
    const channel =
        MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding
        .instance
        .defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => null);
  });

  testWidgets('app boots to the splash screen and reaches the welcome '
      'screen when no session is stored', (tester) async {
    await tester.pumpWidget(const TempCleanApp());

    // Splash is shown first while the session is restored.
    expect(find.byType(SplashScreen), findsOneWidget);

    // The splash waits ~2s before navigating.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);
  });
}
