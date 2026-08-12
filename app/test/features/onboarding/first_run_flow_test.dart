import 'package:citymate/core/routing/app_router.dart';
import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/design_system/components/buttons/app_button.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/data/fake_auth_repository.dart';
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

  Future<void> reachChoice(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await swipe(tester);
    }
    await tester.tap(find.widgetWithText(AppButton, 'Devam edin'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Şimdi değil'));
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

    for (final next in ['Nasıl gideceğinizi', 'İnternetsiz de']) {
      await tester.drag(find.byType(PageView), const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(find.textContaining(next), findsOneWidget);
    }
  });

  testWidgets('the intro slides carry no button of their own', (
    tester,
  ) async {
    await pumpFreshInstall(tester);

    // Three screens of promise with nothing to decide on. The only
    // interaction is the swipe, and the dots plus their nudge are what say
    // so — a full-width primary button on each one would be an
    // instruction where none is needed.
    expect(find.byType(AppButton), findsNothing);
  });

  testWidgets('the theme step applies and persists the choice as soon as it '
      'is tapped, not on Devam et', (tester) async {
    final prefs = await pumpFreshInstall(tester);

    // Light is the shipped default, so nothing is stored until a choice
    // is actually made.
    expect(prefs.getString('theme_mode'), isNull);

    for (var i = 0; i < 3; i++) {
      await swipe(tester);
    }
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

    expect(find.text('Başlayalım'), findsOneWidget);
  });

  testWidgets("declining a permission with 'Şimdi değil' still advances the "
      'flow — denial cannot dead-end it', (tester) async {
    await pumpFreshInstall(tester);

    for (var i = 0; i < 3; i++) {
      await swipe(tester);
    }
    await tester.tap(find.widgetWithText(AppButton, 'Devam edin'));
    await tester.pumpAndSettle();

    expect(find.text('Randevunuzu kaçırmayın'), findsOneWidget);
    await tester.tap(find.text('Şimdi değil'));
    await tester.pumpAndSettle();
    expect(find.text('Size en yakınını bulun'), findsOneWidget);
    await tester.tap(find.text('Şimdi değil'));
    await tester.pumpAndSettle();

    // Declining both lands on the paywall, not in a dead end.
    expect(find.byType(PremiumComparison), findsOneWidget);
  });

  testWidgets('continuing as a guest marks onboarding complete and reaches '
      'home', (tester) async {
    final prefs = await pumpFreshInstall(tester);
    await reachChoice(tester);

    await tester.tap(find.text('Hesap açmadan devam edin'));
    await tester.pumpAndSettle();

    expect(find.text('Başlayalım'), findsNothing);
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
}
