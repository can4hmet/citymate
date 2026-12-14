import 'dart:async';

import 'package:citymate/app.dart';
import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/design_system/components/buttons/app_button.dart';
import 'package:citymate/design_system/components/controls/pulse_button.dart';
import 'package:citymate/design_system/motion/ambient_motion.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/data/fake_auth_repository.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:citymate/features/auth/presentation/screens/sign_up_screen.dart';
import 'package:citymate/features/city/presentation/screens/city_canvas_screen.dart';
import 'package:citymate/features/onboarding/domain/onboarding_slide.dart';
import 'package:citymate/features/onboarding/presentation/widgets/premium_offer.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/geo_fixtures.dart';

/// Delay only the platform write that races with leaving the first-run flow.
class _DelayedPreferences extends Fake implements SharedPreferences {
  _DelayedPreferences(this.prefs, this.write);

  final SharedPreferences prefs;
  final Future<bool> write;

  @override
  bool? getBool(String key) => prefs.getBool(key);

  @override
  String? getString(String key) => prefs.getString(key);

  @override
  Future<bool> setString(String key, String value) =>
      prefs.setString(key, value);

  @override
  Future<bool> setBool(String key, bool value) async {
    if (key == 'onboarding_completed' && !await write) return false;
    return prefs.setBool(key, value);
  }
}

/// End-to-end over the real router: a fresh install has no
/// `onboarding_completed` flag, so the very first frame it can land on is
/// the first-run flow, and every one of its three exits (sign in, sign up,
/// continue as guest) has to actually get the user where they chose to go
/// — and mark the flag, so the flow does not reappear.
void main() {
  setUpAll(loadGeoFixtures);

  // The auth screens carry two endless ambient animations — the core
  // inside the card's parked edge light, and the point travelling
  // around each control's ring — and pumpAndSettle cannot settle
  // either. Held still for the suite; see AmbientMotion.debugStill.
  AmbientMotion.debugStill = true;

  const account = SeedAccount(
    email: 'ayse@example.com',
    password: 'CokGuclu2026',
    displayName: 'Ayşe Yılmaz',
  );
  late FakeAuthRepository auth;

  Future<SharedPreferences> pumpApp(
    WidgetTester tester, {
    Future<bool>? write,
    Size size = const Size(390, 844),
    bool onboarded = false,
    bool settle = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({
      if (onboarded) 'onboarding_completed': true,
    });
    final prefs = await SharedPreferences.getInstance();

    auth = FakeAuthRepository(seed: const [account]);
    await auth.resolveStoredSession();
    addTearDown(auth.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(
            write == null ? prefs : _DelayedPreferences(prefs, write),
          ),
          ...geoOverrides,
          authRepositoryProvider.overrideWithValue(auth),
        ],
        child: const CityMateApp(),
      ),
    );
    if (settle) await tester.pumpAndSettle();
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

  Future<void> reachChoice(
    WidgetTester tester, {
    String theme = 'Sistem',
  }) async {
    const channel = MethodChannel('flutter.baseflow.com/permissions/methods');
    final messenger = tester.binding.defaultBinaryMessenger;
    final requests = <int>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method != 'requestPermissions') return null;
      final id = (call.arguments as List<Object?>).single! as int;
      requests.add(id);
      return {id: PermissionStatus.denied.index};
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    for (var i = 0; i < onboardingSlides.length - 1; i++) {
      await swipe(tester);
    }
    await startFromLastSlide(tester);
    await answerTheme(tester, theme);
    for (final label in const [
      'Bildirimlere izin verin',
      'Konuma izin verin',
    ]) {
      final button = find.widgetWithText(AppButton, label);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
    }
    expect(requests, [
      Permission.notification.value,
      Permission.location.value,
    ]);

    // The paywall sits between the permissions and the account choice.
    await tester.tap(find.widgetWithText(AppButton, 'Ücretsiz devam edin'));
    await tester.pumpAndSettle();
  }

  testWidgets('a fresh install opens on the first-run flow, not home', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.textContaining('Tek şehir'), findsOneWidget);
  });

  testWidgets('the intro slides can be swiped through in order', (
    tester,
  ) async {
    await pumpApp(tester);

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
    await pumpApp(tester);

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
    await pumpApp(tester);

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
    final prefs = await pumpApp(tester);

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
    await pumpApp(tester);
    await reachChoice(tester);

    expect(find.text('Hazırsınız'), findsOneWidget);
  });

  testWidgets('an unavailable permission plugin cannot block the flow', (
    tester,
  ) async {
    await pumpApp(tester);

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

  testWidgets('the offer title fits a small phone with large text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: Center(child: SizedBox(width: 272, child: PremiumCrest())),
        ),
      ),
    );
    expect(find.text('Premium'), findsOneWidget);
  });

  Future<void> searchCity(WidgetTester tester) async {
    expect(find.byType(CityCanvasScreen), findsOneWidget);
    expect(find.text('Şehir seçin'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'mersin');
    await tester.pumpAndSettle();
    expect(find.text('Mersin', findRichText: true), findsOneWidget);
  }

  testWidgets('a guest can search cities after denying both permissions', (
    tester,
  ) async {
    final prefs = await pumpApp(tester, size: const Size(320, 568));
    await reachChoice(tester, theme: 'Açık');

    await tester.tap(find.text('Hesap açmadan devam edin'));
    await tester.pumpAndSettle();

    expect(find.text('Hazırsınız'), findsNothing);
    expect(prefs.getBool('onboarding_completed'), isTrue);
    expect(auth.currentState, isA<AuthGuest>());
    await searchCity(tester);
  });

  testWidgets('an existing user can retry login and search cities after '
      'denying both permissions', (tester) async {
    final prefs = await pumpApp(tester);
    await reachChoice(tester, theme: 'Koyu');
    await tester.tap(find.text('Zaten hesabım var'));
    await tester.pumpAndSettle();

    expect(prefs.getBool('onboarding_completed'), isTrue);
    expect(find.byType(SignInScreen), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, account.email);
    Future<void> submit(String password) async {
      await tester.enterText(find.byType(TextField).last, password);
      await tester.pump();
      await tester.tap(find.widgetWithText(PulseButton, 'Giriş yapın'));
      await tester.pumpAndSettle();
    }

    await submit('YanlisSifre1');
    expect(find.textContaining('E-posta veya şifre hatalı'), findsOneWidget);
    expect(auth.currentState, isA<AuthGuest>());
    await submit(account.password);
    expect(auth.currentState.user?.email, account.email);
    await searchCity(tester);
  });

  for (final (label, screen) in [
    ('Zaten hesabım var', SignInScreen),
    ('Hesap oluşturun', SignUpScreen),
  ]) {
    testWidgets('$label keeps its destination during a slow write', (
      tester,
    ) async {
      final write = Completer<bool>();
      final prefs = await pumpApp(tester, write: write.future);
      await reachChoice(tester);

      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(find.byType(CityCanvasScreen), findsNothing);
      expect(find.byType(screen), findsOneWidget);

      write.complete(true);
      await tester.pumpAndSettle();
      expect(find.byType(screen), findsOneWidget);
      expect(prefs.getBool('onboarding_completed'), isTrue);
    });
  }

  for (final throws in [false, true]) {
    testWidgets('the first tap wins even if writing the flag '
        '${throws ? 'throws' : 'returns false'}', (tester) async {
      final write = Completer<bool>();
      await pumpApp(tester, write: write.future);
      await reachChoice(tester);
      await tester.tap(find.text('Zaten hesabım var'));
      await tester.tap(find.text('Hesap oluşturun'));
      await tester.pumpAndSettle();

      if (throws) {
        write.completeError(PlatformException(code: 'write_failed'));
      } else {
        write.complete(false);
      }
      await tester.pumpAndSettle();
      expect(find.byType(SignInScreen), findsOneWidget);
      expect(
        find.textContaining('Tanıtım tekrar gösterilebilir'),
        findsOneWidget,
      );
    });
  }

  testWidgets('a returning guest — flag already set — never sees the flow '
      'again', (tester) async {
    await pumpApp(tester, onboarded: true);

    expect(find.textContaining('Tek şehir'), findsNothing);
  });

  testWidgets('a returning user never sees a frame of the flow — not even '
      'through the launch portal', (tester) async {
    await pumpApp(tester, onboarded: true, settle: false);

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
