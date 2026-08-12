import 'package:citymate/core/routing/app_router.dart';
import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/design_system/components/buttons/app_button.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/data/fake_auth_repository.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:citymate/features/home/presentation/screens/home_screen.dart';
import 'package:citymate/features/legal/data/legal_documents.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// End-to-end tests over the real router, the real screens and the fake
/// identity provider. They cover the promises §1.11 makes that are easy to
/// break by accident: a guest is never blocked from exploring, a guarded
/// action returns the user to where they were, and no failure message
/// distinguishes a registered address from an unknown one.
void main() {
  late FakeAuthRepository auth;

  Future<void> pumpApp(
    WidgetTester tester, {
    bool resolveSession = true,
  }) async {
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Pre-onboarded: these tests exercise post-onboarding behaviour.
    // The onboarding flow itself has its own dedicated test file.
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    final prefs = await SharedPreferences.getInstance();

    auth = FakeAuthRepository(
      seed: const [
        SeedAccount(
          email: 'ayse@example.com',
          password: 'CokGuclu2026',
          displayName: 'Ayşe Yılmaz',
        ),
      ],
    );
    addTearDown(auth.dispose);
    if (resolveSession) await auth.resolveStoredSession();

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
    if (resolveSession) {
      await tester.pumpAndSettle();
    } else {
      // The splash animation repeats until the session resolves, so
      // pumpAndSettle would never return. Two frames is enough to build
      // the first route.
      await tester.pump();
      await tester.pump();
    }
  }

  testWidgets('a cold start with no session lands on the app, not on '
      'sign-in', (tester) async {
    await pumpApp(tester);

    // Guests land on the real home screen, not redirected to a sign-in
    // screen of its own. Asserted on the screen type rather than on its
    // heading: home offers "Giriş yapın" as an inline choice, so once the
    // sign-in screen's own title became the same words, a text finder
    // could no longer tell the two apart.
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(SignInScreen), findsNothing);
  });

  testWidgets('a guest opening a guarded screen is sent to sign-in and told '
      'why', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Hesabım'));
    await tester.pumpAndSettle();

    expect(find.text('Giriş yapın'), findsWidgets);
    expect(
      find.textContaining('bıraktığınız yere dönersiniz'),
      findsOneWidget,
      reason: 'the detour should explain itself',
    );
    expect(
      find.text('Misafir olarak devam et'),
      findsNothing,
      reason: 'they already chose an action that needs an account',
    );
  });

  testWidgets('signing in returns the user to what they were doing', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Hesabım'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'ayse@example.com');
    await tester.enterText(find.byType(TextField).last, 'CokGuclu2026');
    await tester.pump();
    await tester.tap(find.widgetWithText(AppButton, 'Giriş yapın'));
    await tester.pumpAndSettle();

    // Back on the guarded screen, not dumped on the home screen.
    expect(find.text('Hesabım'), findsWidgets);
    expect(find.text('Ayşe Yılmaz'), findsOneWidget);
  });

  testWidgets('a wrong password and an unknown address read identically', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Hesabım'));
    await tester.pumpAndSettle();

    Future<String> messageFor(String email, String password) async {
      await tester.enterText(find.byType(TextField).first, email);
      await tester.enterText(find.byType(TextField).last, password);
      await tester.pump();
      await tester.tap(find.widgetWithText(AppButton, 'Giriş yapın'));
      await tester.pumpAndSettle();

      return tester.widgetList<Text>(find.textContaining('hatalı')).first.data!;
    }

    // A real account with the wrong password, then an address that does
    // not exist at all. Both submitted through the same form in the same
    // session, so nothing but the message itself can differ.
    final wrongPassword = await messageFor('ayse@example.com', 'YanlisSifre1');
    final unknownAddress = await messageFor(
      'kimse@example.com',
      'YanlisSifre1',
    );

    expect(wrongPassword, unknownAddress);
  });

  testWidgets('sign-up refuses to submit without the mandatory consent, and '
      'says so', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Hesabım'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kayıt olun'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'Mehmet Öztürk');
    await tester.enterText(find.byType(TextField).at(1), 'mehmet@example.com');
    await tester.enterText(find.byType(TextField).at(2), 'CokGuclu2026');
    await tester.pump();

    await tester.tap(find.widgetWithText(AppButton, 'Hesap oluşturun'));
    await tester.pumpAndSettle();

    expect(
      find.text('Devam edebilmek için bu onay gereklidir.'),
      findsOneWidget,
    );
    expect(auth.accountCount, 1, reason: 'only the seeded account exists');
  });

  testWidgets('a completed sign-up goes to the verify step rather than '
      'straight into the app', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Hesabım'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kayıt olun'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'Mehmet Öztürk');
    await tester.enterText(find.byType(TextField).at(1), 'mehmet@example.com');
    await tester.enterText(find.byType(TextField).at(2), 'CokGuclu2026');
    await tester.pump();
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(AppButton, 'Hesap oluşturun'));
    await tester.pumpAndSettle();

    expect(find.text('Gelen kutunuzu kontrol edin'), findsOneWidget);
    expect(find.text('mehmet@example.com'), findsOneWidget);
    expect(auth.accountCount, 2);

    // §12 wants the record to say which version was agreed to, and to
    // keep the optional consent separate from the mandatory ones.
    final recorded = auth.recordedConsents['mehmet@example.com'];
    expect(recorded, isNotNull);
    expect(recorded!.documentVersion, LegalDocuments.currentVersion);
    expect(
      recorded.marketing,
      isFalse,
      reason: 'the marketing box was never ticked',
    );
  });

  testWidgets('the optional consent is recorded separately from the '
      'mandatory ones', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Hesabım'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kayıt olun'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'Mehmet Öztürk');
    await tester.enterText(find.byType(TextField).at(1), 'mehmet@example.com');
    await tester.enterText(find.byType(TextField).at(2), 'CokGuclu2026');
    await tester.pump();
    await tester.tap(find.byType(Checkbox).first);
    await tester.tap(find.byType(Checkbox).last);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(AppButton, 'Hesap oluşturun'));
    await tester.pumpAndSettle();

    expect(auth.recordedConsents['mehmet@example.com']!.marketing, isTrue);
  });

  testWidgets('the mandatory consent opens the documents it names', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Hesabım'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kayıt olun'));
    await tester.pumpAndSettle();

    // A tappable span inside Text.rich, not a Text widget of its own, so
    // it has to be hit through the text range rather than by find.text.
    await tester.tapOnText(
      find.textRange.ofSubstring('KVKK Aydınlatma Metni'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Veri sorumlusu'), findsOneWidget);
    expect(
      find.textContaining('hukuki incelemeden geçmemiştir'),
      findsOneWidget,
      reason: 'a draft has to admit it is a draft',
    );
  });

  testWidgets('password reset never reveals whether the address exists', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Hesabım'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Şifremi unuttum'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'kimse@example.com');
    await tester.pump();
    await tester.tap(
      find.widgetWithText(AppButton, 'Sıfırlama bağlantısı gönder'),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Bu adrese ait bir hesap varsa'),
      findsOneWidget,
    );
  });

  testWidgets('signing out moves the user off the guarded screen', (
    tester,
  ) async {
    await pumpApp(tester);
    await auth.signInWithEmail(
      email: 'ayse@example.com',
      password: 'CokGuclu2026',
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Hesabım'));
    await tester.pumpAndSettle();
    expect(find.text('Ayşe Yılmaz'), findsOneWidget);

    await tester.tap(find.widgetWithText(AppButton, 'Çıkış yap'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Çıkış yap'));
    await tester.pumpAndSettle();

    expect(find.text('Ayşe Yılmaz'), findsNothing);
  });

  testWidgets('an unresolved session holds on the splash screen instead of '
      'guessing', (tester) async {
    await pumpApp(tester, resolveSession: false);

    // The wordmark is part of the logo artwork now rather than live
    // text, so the semantic label is what stands in for it.
    expect(find.bySemanticsLabel('CityMate, Şehir Rehberi'), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);

    await auth.resolveStoredSession();
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('a guarded deep link cannot smuggle an off-site return target', (
    tester,
  ) async {
    await pumpApp(tester);
    final context = tester.element(find.byType(HomeScreen));

    // Sign in with a hostile ?from=, then confirm the user lands at home.
    GoRouter.of(context).go(
      AppRoutes.signInPathReturningTo('https://evil.example/steal'),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'ayse@example.com');
    await tester.enterText(find.byType(TextField).last, 'CokGuclu2026');
    await tester.pump();
    await tester.tap(find.widgetWithText(AppButton, 'Giriş yapın'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
  });

  test('AppUser.toString keeps personal data out of logs', () {
    const user = AppUser(
      id: 'u1',
      email: 'ayse@example.com',
      displayName: 'Ayşe Yılmaz',
      accountType: AccountType.user,
      isEmailConfirmed: true,
    );

    expect(user.toString(), isNot(contains('ayse@example.com')));
    expect(user.toString(), isNot(contains('Ayşe')));
  });
}
