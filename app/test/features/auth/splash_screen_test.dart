import 'package:citymate/app.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/design_system/motion/ambient_motion.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/data/fake_auth_repository.dart';
import 'package:citymate/features/auth/presentation/screens/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('reduced motion opens interactive onboarding without waiting '
      'for the splash animation', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    AmbientMotion.debugStill = true;
    addTearDown(() => AmbientMotion.debugStill = false);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final auth = FakeAuthRepository();
    addTearDown(auth.dispose);
    await auth.resolveStoredSession();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(auth),
        ],
        child: const CityMateApp(),
      ),
    );
    // The splash also paints the first slide, but ignores gestures on it.
    // Check the hand-off before advancing the clock for the swipe.
    await tester.pump();
    await tester.pump();
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.textContaining('Tek şehir'), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nasıl gideceğinizi'), findsOneWidget);
  });
}
