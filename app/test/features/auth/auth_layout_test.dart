import 'package:citymate/core/routing/app_router.dart';
import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/design_system/motion/ambient_motion.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/data/fake_auth_repository.dart';
import 'package:citymate/features/auth/presentation/widgets/auth_shell.dart';
import 'package:citymate/features/legal/data/legal_documents.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The parts of the "done" definition (§1.6) that are about layout rather
/// than behaviour: both themes, small screens, long Turkish text, and an
/// enlarged text scale.
///
/// These are worth automating rather than eyeballing because an overflow
/// is an exception in a widget test — the framework fails the test on its
/// own, so every screen below is checked on every run instead of whenever
/// somebody remembers to open it on a small phone.
///
/// The narrow size is a 320×568 logical window, which is the smallest
/// screen still in real use. The text scale of 1.3 is roughly the third
/// notch of the Android font-size slider — not an extreme, just a setting
/// plenty of people actually have on.
void main() {
  // The auth screens carry two endless ambient animations — the core
  // inside the card's parked edge light, and the point travelling
  // around each control's ring — and pumpAndSettle cannot settle
  // either. Held still for the suite; see AmbientMotion.debugStill.
  AmbientMotion.debugStill = true;

  // Holds the code field's caret solid for the whole suite. It is the flag
  // Flutter's own text cursor checks for exactly this reason: a blink is an
  // animation with no end, and `pumpAndSettle` on a screen showing one waits
  // until it times out rather than settling. See CodeCells._mayBlink.
  EditableText.debugDeterministicCursor = true;

  const sizes = <String, Size>{
    'small phone': Size(320, 568),
    'tall phone': Size(412, 915),
  };

  const scales = <double>[1, 1.3];

  Future<FakeAuthRepository> pumpAt(
    WidgetTester tester, {
    required String location,
    required Size size,
    required ThemeMode themeMode,
    required double textScale,
    bool signedIn = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Pre-onboarded: these tests exercise post-onboarding behaviour.
    // The onboarding flow itself has its own dedicated test file.
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    final prefs = await SharedPreferences.getInstance();

    final auth = FakeAuthRepository(
      seed: const [
        SeedAccount(
          email: 'ayse.yilmaz@ornek-sirket.com.tr',
          password: 'CokGuclu2026',
          // A long name with Turkish characters throughout: the account
          // card and the greeting both render it.
          displayName: 'Ayşe Gülşah Çiçekoğlu Şahingöz',
        ),
      ],
    );
    addTearDown(auth.dispose);
    await auth.resolveStoredSession();
    if (signedIn) {
      await auth.signInWithEmail(
        email: 'ayse.yilmaz@ornek-sirket.com.tr',
        password: 'CokGuclu2026',
      );
    }

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(auth),
        ],
        child: Consumer(
          builder: (context, ref, _) => MaterialApp.router(
            themeMode: themeMode,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            routerConfig: ref.watch(appRouterProvider),
            builder: (context, child) => MediaQuery.withClampedTextScaling(
              minScaleFactor: textScale,
              maxScaleFactor: textScale,
              child: child!,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    if (location != AppRoutes.home) {
      final router = tester.state<NavigatorState>(find.byType(Navigator));
      // Navigating through the router rather than pumping the screen
      // directly, so the guard, the transitions and the scaffold are all
      // part of what is being measured.
      router.context.go(location);
      await tester.pumpAndSettle();
    }

    return auth;
  }

  final screens = <String, ({String location, bool signedIn})>{
    'sign-in': (location: AppRoutes.signIn, signedIn: false),
    'sign-up': (location: AppRoutes.signUp, signedIn: false),
    'forgot password': (location: AppRoutes.forgotPassword, signedIn: false),
    'new password': (location: AppRoutes.newPassword, signedIn: true),
    'verify email code': (
      location: AppRoutes.verifyCodePath(
        channel: 'eposta',
        destination: 'ayse.yilmaz@ornek-sirket.com.tr',
      ),
      signedIn: false,
    ),
    'verify phone code': (
      location: AppRoutes.verifyCodePath(
        channel: 'telefon',
        destination: '+905551112233',
      ),
      signedIn: false,
    ),
    'phone sign-in': (location: AppRoutes.phoneSignIn, signedIn: false),
    'account': (location: AppRoutes.settings, signedIn: true),
    // Open to guests now, and a guest sees a different header and a
    // different first group — a state §1.6 wants checked in both themes and
    // at both text sizes like any other.
    'settings as a guest': (location: AppRoutes.settings, signedIn: false),
    'legal document': (
      location: AppRoutes.legalDocumentPath(LegalDocuments.kvkkId),
      signedIn: false,
    ),
  };

  for (final MapEntry(key: screenName, value: screen) in screens.entries) {
    for (final MapEntry(key: sizeName, value: size) in sizes.entries) {
      for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
        for (final scale in scales) {
          testWidgets(
            '$screenName fits a $sizeName in ${themeMode.name} theme at '
            '${scale}x text',
            (tester) async {
              await pumpAt(
                tester,
                location: screen.location,
                size: size,
                themeMode: themeMode,
                textScale: scale,
                signedIn: screen.signedIn,
              );

              // Reaching here without a thrown overflow is the assertion:
              // a RenderFlex that cannot fit its children raises during
              // layout and fails the test. The explicit check below only
              // guards against the screen having failed to render at all.
              expect(find.byType(Scaffold), findsWidgets);
            },
          );
        }
      }
    }
  }

  testWidgets('the sign-up form stays reachable with the keyboard open', (
    tester,
  ) async {
    await pumpAt(
      tester,
      location: AppRoutes.signUp,
      size: const Size(320, 568),
      themeMode: ThemeMode.dark,
      textScale: 1,
    );

    // Focus the last field, then simulate the keyboard covering the bottom
    // half of a short screen. §1.6 item 7: the layout must not break and
    // the field must not end up underneath it.
    await tester.tap(find.byType(TextField).at(2));
    await tester.pumpAndSettle();

    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byType(TextField).at(2));
    await tester.pumpAndSettle();

    expect(find.byType(TextField).at(2), findsOneWidget);
  });
  group('registration consent', () {
    setUpAll(() async {
      // Check the width of the actual Turkish label rather than Ahem's
      // fixed-width placeholder glyphs.
      final font = FontLoader('Manrope')
        ..addFont(
          rootBundle.load('assets/fonts/Manrope/Manrope-VariableFont.ttf'),
        );
      await font.load();
    });

    for (final theme in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets(
        'consent exit stays readable and tappable at large text in ${theme.name}',
        (tester) async {
          final auth = await pumpAt(
            tester,
            location: AppRoutes.home,
            size: const Size(320, 640),
            themeMode: theme,
            textScale: 1.8,
          );
          auth.googleEnabled = true;
          await auth.signInWithGoogle();
          await tester.pumpAndSettle();
          final label = tester.renderObject<RenderParagraph>(
            find.text('Çıkış yap'),
          );
          expect(label.didExceedMaxLines, isFalse);
          final button = find.widgetWithText(CardTextAction, 'Çıkış yap');
          expect(tester.getSize(button).height, greaterThanOrEqualTo(44));
          expect(tester.getSize(button).width, greaterThanOrEqualTo(44));
          final options = find.text('Hesap seçenekleri');
          await tester.ensureVisible(options);
          await tester.pumpAndSettle();
          await tester.tap(options);
          await tester.pumpAndSettle();
          final delete = find.text('Hesabımı sil');
          await tester.ensureVisible(delete);
          await tester.pumpAndSettle();
          await tester.tap(delete);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Vazgeç'));
          await tester.pumpAndSettle();
          await tester.ensureVisible(button);
          await tester.pumpAndSettle();
          await tester.tap(button);
          await tester.pumpAndSettle();
          expect(auth.currentState.user, isNull);
        },
      );
    }
  });
}
