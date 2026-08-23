import 'package:citymate/core/routing/app_router.dart';
import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/design_system/components/buttons/app_button.dart';
import 'package:citymate/design_system/motion/ambient_motion.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/data/fake_auth_repository.dart';
import 'package:citymate/features/onboarding/domain/onboarding_slide.dart';
import 'package:citymate/features/onboarding/presentation/widgets/premium_offer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// End-to-end over the real router: a fresh install has no
/// `onboarding_completed` flag, so the very first frame it can land on is
/// the first-run flow, and every one of its three exits (sign in, sign up,
/// continue as guest) has to actually get the user where they chose to go
/// — and mark the flag, so the flow does not reappear.
void main() {
  // The auth screens carry two endless ambient animations — the core
  // inside the card's parked edge light, and the point travelling
  // around each control's ring — and pumpAndSettle cannot settle
  // either. Held still for the suite; see AmbientMotion.debugStill.
  AmbientMotion.debugStill = true;

  Future<SharedPreferences> pumpFreshInstall(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // No 'onboarding_completed' key at all: exactly what SharedPreferences
    // looks like on a device that has never run the app.
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final auth = FakeAuthRepository();
    await auth.resolveStoredSession();
    addTearDown(auth.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(auth),
        ],
        child: Consumer(
          builder: (context, ref, _) => MaterialApp.router(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            // Wired the way the real app wires it, so the theme-step test
            // below checks the choice actually reaching the app rather
            // than just a provider being written to.
            themeMode: ref.watch(themeModeControllerProvider),
            routerConfig: ref.watch(appRouterProvider),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return prefs;
  }

  /// Intro slides, theme, both permission primes, and out the far side.
  /// The route through changed when the slides became swipeable and the
  /// button under them became a skip, so it lives in one place now rather
  /// than being re-typed with a different number of taps in every test.
  Future<void> swipe(WidgetTester tester) async {
    await tester.drag(find.byType(PageView), const Offset(-400, 0));
    await tester.pumpAndSettle();
  }

  /// The last slide's button is deliberately late; nothing downstream can
  /// be reached until it has arrived.
  Future<void> startFromLastSlide(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 2600));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppButton, 'Hadi başlayalım'));
    await tester.pumpAndSettle();
  }

  /// The theme step reveals its button once it has an answer.
  Future<void> answerTheme(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppButton, 'Devam edin'));
    await tester.pumpAndSettle();
  }

  Future<void> reachChoice(WidgetTester tester) async {
    for (var i = 0; i < onboardingSlides.length - 1; i++) {
      await swipe(tester);
    }
    await startFromLastSlide(tester);
    await answerTheme(tester, 'Sistem');
    // Both permission steps carry a single button. The plugin's channel
    // is not bound in a test, which is the same path a denial takes: the
    // flow moves on regardless.
    for (final label in const [
      'Bildirimlere izin verin',
      'Konuma izin verin',
    ]) {
      await tester.tap(find.widgetWithText(AppButton, label));
      // The request is bounded at five seconds so an unanswering platform
      // channel cannot strand the flow; a test is exactly that case.
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
    }
    // The paywall sits between the permissions and the account choice.
    await tester.tap(find.widgetWithText(AppButton, 'Ücretsiz devam edin'));
    await tester.pumpAndSettle();
  }

  testWidgets('a fresh install opens on the first-run flow, not home', (
    tester,
  ) async {
    await pumpFreshInstall(tester);

    expect(find.textContaining('Tek şehir'), findsOneWidget);
  });

  testWidgets('the intro slides can be swiped through in order', (
    tester,
  ) async {
    await pumpFreshInstall(tester);

    expect(find.textContaining('Tek şehir'), findsOneWidget);

    for (final next in [
      'Nasıl gideceğinizi',
      'İnternetsiz de',
      'Pusula bulsun',
    ]) {
      await tester.drag(find.byType(PageView), const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(find.textContaining(next), findsOneWidget);
    }
  });

  testWidgets('the first slides carry no button, and the last one grows '
      'its button late', (tester) async {
    await pumpFreshInstall(tester);

    // Opacity rather than the IgnorePointer: the button sits inside
    // several of those (the PageView contributes its own), and the one
    // this screen controls is not reliably the first of them.
    double startOpacity() => tester
        .widget<AnimatedOpacity>(
          find
              .ancestor(
                of: find.widgetWithText(AppButton, 'Hadi başlayalım'),
                matching: find.byType(AnimatedOpacity),
              )
              .first,
        )
        .opacity;

    // Screens of promise with nothing to decide on. The button lives in
    // the slot every step shares, so it is built here too — but it is
    // invisible and cannot be pressed until the last slide has been up
    // for a moment.
    expect(startOpacity(), 0);

    // Every slide but the last: still no way on but the gesture.
    for (var i = 0; i < onboardingSlides.length - 2; i++) {
      await swipe(tester);
      expect(startOpacity(), 0);
    }

    // The last slide does carry one — but not immediately. Stepped by
    // hand rather than settled: pumpAndSettle runs the clock forward
    // until nothing is scheduled, which jumps straight past the delay
    // this test exists to check.
    await tester.drag(find.byType(PageView), const Offset(-400, 0));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.widgetWithText(AppButton, 'Hadi başlayalım'), findsOneWidget);
    expect(
      startOpacity(),
      0,
      reason: 'the start button is visible the instant the slide arrives',
    );

    await tester.pump(const Duration(milliseconds: 2600));
    await tester.pump(const Duration(milliseconds: 500));
    expect(startOpacity(), 1);
  });

  testWidgets('the theme step starts unanswered and only then offers a way '
      'on', (tester) async {
    await pumpFreshInstall(tester);

    for (var i = 0; i < onboardingSlides.length - 1; i++) {
      await swipe(tester);
    }
    await startFromLastSlide(tester);

    double continueOpacity() => tester
        .widget<AnimatedOpacity>(
          find
              .ancestor(
                of: find.widgetWithText(AppButton, 'Devam edin'),
                matching: find.byType(AnimatedOpacity),
              )
              .first,
        )
        .opacity;

    // Nothing preselected, and nothing to press until there is an answer.
    expect(find.text('Nasıl görünsün?'), findsOneWidget);
    expect(continueOpacity(), 0);

    await tester.tap(find.text('Koyu'));
    await tester.pumpAndSettle();
    expect(continueOpacity(), 1);

    // It waits: the step is left by pressing, not by standing still.
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Nasıl görünsün?'), findsOneWidget);
  });

  testWidgets('the theme step applies and persists the choice as soon as it '
      'is tapped, not on Devam et', (tester) async {
    final prefs = await pumpFreshInstall(tester);

    // Light is the shipped default, so nothing is stored until a choice
    // is actually made.
    expect(prefs.getString('theme_mode'), isNull);

    for (var i = 0; i < onboardingSlides.length - 1; i++) {
      await swipe(tester);
    }
    await startFromLastSlide(tester);
    expect(find.text('Nasıl görünsün?'), findsOneWidget);

    await tester.tap(find.text('Koyu'));
    await tester.pumpAndSettle();

    expect(prefs.getString('theme_mode'), 'dark');
    // And it has already taken effect on screen — the reason the choice
    // is not deferred to the Devam et button.
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
  });

  testWidgets('the flow reaches its last page', (tester) async {
    await pumpFreshInstall(tester);
    await reachChoice(tester);

    expect(find.text('Hazırsınız'), findsOneWidget);
  });

  testWidgets('a permission answered either way still advances the flow — '
      'denial cannot dead-end it', (tester) async {
    await pumpFreshInstall(tester);

    for (var i = 0; i < onboardingSlides.length - 1; i++) {
      await swipe(tester);
    }
    await startFromLastSlide(tester);
    await answerTheme(tester, 'Sistem');

    expect(find.text('Randevunuzu kaçırmayın'), findsOneWidget);
    await tester.tap(
      find.widgetWithText(AppButton, 'Bildirimlere izin verin'),
    );
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.text('Size en yakınını bulun'), findsOneWidget);
    await tester.tap(find.widgetWithText(AppButton, 'Konuma izin verin'));
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();

    // The plugin channel is unbound in a test, which is the path a denial
    // takes too: either way this lands on the paywall, not in a dead end.
    expect(find.byType(PremiumComparison), findsOneWidget);
  });

  testWidgets('continuing as a guest marks onboarding complete and reaches '
      'home', (tester) async {
    final prefs = await pumpFreshInstall(tester);
    await reachChoice(tester);

    await tester.tap(find.text('Hesap açmadan devam edin'));
    await tester.pumpAndSettle();

    expect(find.text('Hazırsınız'), findsNothing);
    expect(prefs.getBool('onboarding_completed'), isTrue);
  });

  testWidgets('choosing sign-up from the flow reaches the real sign-up '
      'screen, and the flow does not return on its own', (tester) async {
    final prefs = await pumpFreshInstall(tester);
    await reachChoice(tester);

    await tester.tap(find.text('Hesap oluşturun'));
    await tester.pumpAndSettle();

    expect(find.text('Hesap oluşturun'), findsWidgets);
    expect(prefs.getBool('onboarding_completed'), isTrue);
  });

  testWidgets('a returning guest — flag already set — never sees the flow '
      'again', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    final prefs = await SharedPreferences.getInstance();
    final auth = FakeAuthRepository();
    await auth.resolveStoredSession();
    addTearDown(auth.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(auth),
        ],
        child: Consumer(
          builder: (context, ref, _) => MaterialApp.router(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            routerConfig: ref.watch(appRouterProvider),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Tek şehir'), findsNothing);
  });

  testWidgets('a returning user never sees a frame of the flow — not even '
      'through the launch portal', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    final prefs = await SharedPreferences.getInstance();
    final auth = FakeAuthRepository();
    await auth.resolveStoredSession();
    addTearDown(auth.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(auth),
        ],
        child: Consumer(
          builder: (context, ref, _) => MaterialApp.router(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            routerConfig: ref.watch(appRouterProvider),
          ),
        ),
      ),
    );

    // **Frame by frame, not pumpAndSettle.** Settling jumps to the end and
    // would have passed while the bug this covers was live: the launch
    // portal built the first-run flow behind itself on every launch, so a
    // returning user got a glimpse of slide one and then a cut to the app.
    // The only way to catch that is to look at the frames in between.
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(
        find.textContaining('Tek şehir'),
        findsNothing,
        reason:
            'the intro slide appeared ${i * 50}ms into a returning '
            'launch',
      );
    }
    await tester.pumpAndSettle();
  });
}
