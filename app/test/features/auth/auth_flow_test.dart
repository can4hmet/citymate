import 'dart:async';

import 'package:citymate/core/routing/app_router.dart';
import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/design_system/components/controls/flash_notice.dart';
import 'package:citymate/design_system/components/controls/mark_checkbox.dart';
import 'package:citymate/design_system/components/controls/pulse_button.dart';
import 'package:citymate/design_system/motion/ambient_motion.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/data/fake_auth_repository.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/auth/domain/sign_up_outcome.dart';
import 'package:citymate/features/auth/presentation/auth_failure_messages.dart';
import 'package:citymate/features/auth/presentation/screens/phone_sign_in_screen.dart';
import 'package:citymate/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:citymate/features/auth/presentation/screens/sign_up_screen.dart';
import 'package:citymate/features/auth/presentation/screens/splash_screen.dart';
import 'package:citymate/features/auth/presentation/screens/verify_code_screen.dart';
import 'package:citymate/features/city/presentation/screens/city_canvas_screen.dart';
import 'package:citymate/features/legal/data/legal_documents.dart';
import 'package:citymate/features/legal/presentation/legal_document_screen.dart';
import 'package:citymate/features/settings/presentation/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_map_surface.dart';
import '../../support/geo_fixtures.dart';

const _confirmed = SeedAccount(
  email: 'ayse@example.com',
  password: 'CokGuclu2026',
  displayName: 'Ayşe Yılmaz',
);

class _PendingRegistration extends FakeAuthRepository {
  bool marketingOffline = false;

  @override
  Future<bool> marketingConsentGranted() async {
    if (marketingOffline) throw const AuthFailure.network();
    return super.marketingConsentGranted();
  }

  bool offline = false;
  bool deny = false;
  bool outdated = false;

  @override
  Future<RegistrationStatus> registrationStatus(String userId) async {
    if (offline) throw const AuthFailure.network();
    if (outdated) return RegistrationStatus.outdated;
    return super.registrationStatus(userId);
  }

  @override
  Future<RegistrationStatus> acceptRegistration({
    required String userId,
    required ConsentDecisions decision,
  }) async {
    if (deny) throw const AuthFailure.invalidCredentials();
    return super.acceptRegistration(userId: userId, decision: decision);
  }
}

class _PendingCode extends FakeAuthRepository {
  final response = Completer<AppUser>();

  @override
  Future<AppUser> verifyEmailCode({
    required String email,
    required String code,
    ConsentDecisions? consents,
  }) => response.future;
}

class _DelayedProof extends FakeAuthRepository {
  final release = Completer<void>();

  @override
  Future<AppUser> verifyEmailCode({
    required String email,
    required String code,
    ConsentDecisions? consents,
  }) async {
    final user = await super.verifyEmailCode(
      email: email,
      code: code,
      consents: consents,
    );
    // The session event arrives while the real repository is saving proof.
    await release.future;
    return user;
  }

  @override
  Future<RegistrationStatus> registrationStatus(String userId) async {
    await release.future;
    return super.registrationStatus(userId);
  }
}

class _DelayedSignOut extends FakeAuthRepository {
  _DelayedSignOut() : super(seed: const [_confirmed]);

  final revoked = Completer<void>();

  @override
  Future<void> signOut({bool allDevices = false}) async {
    // GoTrue publishes signedOut locally before waiting for the network.
    await super.signOut(allDevices: allDevices);
    await revoked.future;
  }
}

class _DelayedReset extends FakeAuthRepository {
  _DelayedReset() : super(seed: const [_confirmed]);

  final update = Completer<void>();

  @override
  Future<void> updatePassword(String newPassword) async {
    await update.future;
    await super.updatePassword(newPassword);
  }
}

const _unconfirmed = SeedAccount(
  email: 'deniz@example.com',
  password: 'CokGuclu2026',
  displayName: 'Deniz',
  isConfirmed: false,
);

class _DelayedSignUp extends FakeAuthRepository {
  final submitted = Completer<void>();

  @override
  Future<SignUpOutcome> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
    required AccountType accountType,
    required ConsentDecisions consents,
  }) async {
    await submitted.future;
    return super.signUpWithEmail(
      email: email,
      password: password,
      displayName: displayName,
      accountType: accountType,
      consents: consents,
    );
  }
}

class _BrowserSignIn extends FakeAuthRepository {
  bool launched = false;

  @override
  Future<void> signInWithGoogle() async {
    launched = true;
  }

  Future<void> completeSignIn() => super.signInWithGoogle();
}

class _DelayedResend extends FakeAuthRepository {
  _DelayedResend() : super(seed: const [_unconfirmed]);

  final firstSend = Completer<void>();
  final attempts = <String>[];

  @override
  Future<void> resendConfirmationEmail(String email) async {
    attempts.add(email);
    if (attempts.length == 1) await firstSend.future;
    await super.resendConfirmationEmail(email);
  }
}

/// End-to-end tests over the real router, the real screens and the fake
/// identity provider. They cover the promises §1.11 makes that are easy to
/// break by accident: a guest is never blocked from exploring, a guarded
/// action returns the user to where they were, and no failure message
/// distinguishes a registered address from an unknown one.
/// The way a visitor actually reaches sign-in now.
///
/// Settings used to be guarded, so tapping the map's account button sent a
/// guest straight to the sign-in screen and every test below used that as
/// its front door. It is open now — most of that tree is about the device —
/// and the door is the "Giriş yapın" row inside it. Signed in, there is no
/// such row and the settings screen is the destination, which is why this
/// only takes the second step when the step is there.
Future<void> openAccountDoor(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Ayarlar'));
  await tester.pumpAndSettle();
  final door = find.text('Giriş yapın');
  if (door.evaluate().isEmpty) return;
  await tester.tap(door);
  await tester.pumpAndSettle();
}

Future<void> acceptDocuments(WidgetTester tester) async {
  expect(tester.widget<MarkCheckbox>(find.byType(MarkCheckbox)).value, isFalse);
  await tester.tap(find.byType(MarkCheckbox));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(PulseButton, 'Onayla ve devam et'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadGeoFixtures);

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

  late FakeAuthRepository auth;

  Future<void> pumpApp(
    WidgetTester tester, {
    bool resolveSession = true,
    FakeAuthRepository? repository,
  }) async {
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Pre-onboarded: these tests exercise post-onboarding behaviour.
    // The onboarding flow itself has its own dedicated test file.
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    final prefs = await SharedPreferences.getInstance();

    auth = repository ?? FakeAuthRepository(seed: const [_confirmed]);
    addTearDown(auth.dispose);
    if (resolveSession) await auth.resolveStoredSession();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(auth),
          fakeMapSurface,
          ...geoOverrides,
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
    expect(find.byType(CityCanvasScreen), findsOneWidget);
    expect(find.byType(SignInScreen), findsNothing);
  });

  testWidgets('a guest opening a guarded screen is sent to sign-in and told '
      'why', (tester) async {
    await pumpApp(tester);

    await openAccountDoor(tester);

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

  testWidgets('sign-in shows a back control only when there is somewhere '
      'back to go', (tester) async {
    await pumpApp(tester);

    // Landed straight on sign-in with nothing behind it, carrying the
    // returnTo the first-run flow sets. An arrow here would point at
    // nothing, and the copy must not claim they were stopped mid-action.
    final router = tester.state<NavigatorState>(find.byType(Navigator));
    router.context.go(AppRoutes.signInPathReturningTo(AppRoutes.home));
    await tester.pumpAndSettle();
    expect(find.text('Tekrar hoş geldiniz'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Geri'),
      findsNothing,
      reason: 'nothing to pop and no guard sent them: the way out is Misafir',
    );
    expect(
      find.text('Misafir'),
      findsOneWidget,
      reason: 'and that way out has to actually be on the screen',
    );

    // Pushing sign-up gives both controls something to do, and they do
    // different things: the card's names the screen behind it in the flow,
    // the floating one leaves the flow altogether.
    await tester.tap(find.text('Kayıt olun'));
    await tester.pumpAndSettle();
    expect(find.text('Hesabınızı oluşturun'), findsOneWidget);
    expect(find.bySemanticsLabel('Geri'), findsOneWidget);

    await tester.tap(find.text('Giriş yap'));
    await tester.pumpAndSettle();
    expect(
      find.text('Tekrar hoş geldiniz'),
      findsOneWidget,
      reason: "the card's control moves within the flow",
    );

    await tester.tap(find.text('Kayıt olun'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Geri'));
    await tester.pumpAndSettle();
    expect(
      find.byType(CityCanvasScreen),
      findsOneWidget,
      reason: 'the floating arrow goes back into the app, not to sign-in',
    );
  });

  testWidgets('signing in returns the user to what they were doing', (
    tester,
  ) async {
    await pumpApp(tester);

    await openAccountDoor(tester);

    await tester.enterText(find.byType(TextField).first, 'ayse@example.com');
    await tester.enterText(find.byType(TextField).last, 'CokGuclu2026');
    await tester.pump();
    await tester.tap(find.widgetWithText(PulseButton, 'Giriş yapın'));
    await tester.pumpAndSettle();

    // Back on the guarded screen, not dumped on the home screen.
    expect(find.text('Ayarlar'), findsWidgets);
    expect(find.text('Ayşe Yılmaz'), findsOneWidget);
  });

  testWidgets('a wrong password and an unknown address read identically', (
    tester,
  ) async {
    await pumpApp(tester);
    await openAccountDoor(tester);

    Future<String> messageFor(String email, String password) async {
      await tester.enterText(find.byType(TextField).first, email);
      await tester.enterText(find.byType(TextField).last, password);
      await tester.pump();
      await tester.tap(find.widgetWithText(PulseButton, 'Giriş yapın'));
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

  Future<void> submitRegistration(
    WidgetTester tester, {
    bool waitForResult = true,
  }) async {
    await tester.enterText(find.byType(TextField).at(0), 'Mehmet Öztürk');
    await tester.enterText(find.byType(TextField).at(1), 'mehmet@example.com');
    await tester.enterText(find.byType(TextField).at(2), 'CokGuclu2026');
    await tester.pump();
    await tester.tap(find.byType(MarkCheckbox).first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PulseButton, 'Hesap oluşturun'));
    await tester.pump();
    if (waitForResult) await tester.pumpAndSettle();
  }

  Future<void> openPath(WidgetTester tester, String path) async {
    tester.element(find.byType(Navigator)).go(path);
    await tester.pumpAndSettle();
  }

  testWidgets('sign-up refuses to submit without the mandatory consent, and '
      'says so', (tester) async {
    await pumpApp(tester);
    await openAccountDoor(tester);
    await tester.tap(find.text('Kayıt olun'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'Mehmet Öztürk');
    await tester.enterText(find.byType(TextField).at(1), 'mehmet@example.com');
    await tester.enterText(find.byType(TextField).at(2), 'CokGuclu2026');
    await tester.pump();

    await tester.tap(find.widgetWithText(PulseButton, 'Hesap oluşturun'));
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
    await openAccountDoor(tester);
    await tester.tap(find.text('Kayıt olun'));
    await tester.pumpAndSettle();

    await submitRegistration(tester);

    expect(find.text('E-postanızı doğrulayın'), findsOneWidget);
    expect(find.text('mehmet@example.com'), findsOneWidget);
    expect(auth.accountCount, 2);

    // Typing somebody else's address cannot establish proof.
    expect(auth.recordedConsents['mehmet@example.com'], isNull);
  });

  testWidgets('sign-up asks for the mandatory consent and nothing else — the '
      'optional one is not bundled into the form', (tester) async {
    await pumpApp(tester);
    await openAccountDoor(tester);
    await tester.tap(find.text('Kayıt olun'));
    await tester.pumpAndSettle();

    // §12 requires the optional consent to be collected separately from
    // the mandatory ones. Two identical checkboxes in one block is the
    // closest a form gets to bundling them without doing it, so the
    // marketing consent is asked for in Ayarlar → Bildirimler instead —
    // where it can be withdrawn as easily as it is given, and where the
    // person has seen what the app actually sends.
    expect(find.byType(MarkCheckbox), findsOneWidget);
    expect(find.textContaining('Kampanya'), findsNothing);
  });

  testWidgets('the mandatory consent opens the documents it names', (
    tester,
  ) async {
    await pumpApp(tester);
    await openAccountDoor(tester);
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

  testWidgets('the reset screen says when an address has no account, and '
      'offers to create one', (tester) async {
    await pumpApp(tester);
    await openAccountDoor(tester);
    await tester.tap(find.text('Şifremi unuttum'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'kimse@example.com');
    await tester.pump();
    await tester.tap(find.widgetWithText(PulseButton, 'Sıfırlama kodu gönder'));
    await tester.pumpAndSettle();

    // **A deliberate exception to §1.11's enumeration rule, decided by the
    // product owner.** The safe wording left someone who mistyped their
    // address waiting for a message that was never sent. Sign-in is still
    // vague — the test below this one holds that line — so a password
    // guess cannot be told apart from an unknown user.
    expect(find.textContaining('kayıtlı bir hesap bulamadık'), findsOneWidget);
    expect(
      find.widgetWithText(PulseButton, 'Bu adresle kayıt olun'),
      findsOneWidget,
    );
    expect(auth.sentCodes, isEmpty, reason: 'nothing to send, nothing sent');

    await tester.tap(find.text('Bu adresle kayıt olun'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Giriş yap'));
    await tester.pumpAndSettle();
    final login = tester.widget<SignInScreen>(find.byType(SignInScreen));
    expect(login.returnTo, AppRoutes.settings);
    await tester.tap(find.text('Şifremi unuttum'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'kimse@example.com');
    await tester.pump();
    await tester.tap(find.text('Sıfırlama kodu gönder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bu adresle kayıt olun'));
    await tester.pumpAndSettle();
    await submitRegistration(tester);
    final verify = tester.widget<VerifyCodeScreen>(
      find.byType(VerifyCodeScreen),
    );
    expect(verify.returnTo, AppRoutes.settings);
  });

  testWidgets('a registered address gets a code and no verdict about '
      'itself', (tester) async {
    await pumpApp(tester);
    await openAccountDoor(tester);
    await tester.tap(find.text('Şifremi unuttum'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'ayse@example.com');
    await tester.pump();
    await tester.tap(find.widgetWithText(PulseButton, 'Sıfırlama kodu gönder'));
    await tester.pumpAndSettle();

    expect(find.textContaining('kayıtlı bir hesap bulamadık'), findsNothing);
    expect(auth.sentCodes['ayse@example.com'], FakeAuthRepository.validCode);
  });

  testWidgets(
    'privacy documents return to their category and city selection leaves settings',
    (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byTooltip('Ayarlar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gizlilik ve güvenlik'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gizlilik Politikası'));
      await tester.pumpAndSettle();
      expect(find.byType(LegalDocumentScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('İki adımlı doğrulama'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Konum ve harita'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Şehir seçimi'));
      await tester.pumpAndSettle();
      expect(find.byType(CityCanvasScreen), findsOneWidget);
      expect(find.byType(SettingsScreen), findsNothing);
    },
  );

  testWidgets('the optional marketing consent can be given and withdrawn '
      'from the account screen, and each decision is recorded against the '
      'document version', (tester) async {
    await pumpApp(tester);
    await auth.signInWithEmail(
      email: 'ayse@example.com',
      password: 'CokGuclu2026',
    );
    await tester.pumpAndSettle();

    await openAccountDoor(tester);
    await tester.tap(find.text('Bildirimler'));
    await tester.pumpAndSettle();

    // Sign-up never asked for it, so it starts refused (§12: no consent
    // arrives already given).
    expect(await auth.marketingConsentGranted(), isFalse);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);

    await tester.ensureVisible(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(await auth.marketingConsentGranted(), isTrue);
    expect(
      auth.recordedConsentVersions['ayse@example.com'],
      LegalDocuments.currentVersion,
      reason:
          'a decision without a document version is not a record of '
          'what was agreed to',
    );

    // And back off again, in one tap: withdrawing may not cost more than
    // giving did.
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(await auth.marketingConsentGranted(), isFalse);
  });

  testWidgets('open settings reload marketing consent on account change', (
    tester,
  ) async {
    await pumpApp(tester);
    auth.googleEnabled = true;
    await auth.signInWithGoogle();
    await tester.pumpAndSettle();
    await acceptDocuments(tester);
    await openAccountDoor(tester);
    await tester.tap(find.text('Bildirimler'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);

    await auth.signInWithEmail(
      email: _confirmed.email,
      password: _confirmed.password,
    );
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
  });

  testWidgets(
    'offline consent check and denied write both fail closed and retry',
    (tester) async {
      final repository = _PendingRegistration()
        ..offline = true
        ..googleEnabled = true;
      await repository.signInWithGoogle();
      await pumpApp(tester, repository: repository);
      expect(find.text('Tekrar dene'), findsOneWidget);
      expect(find.byType(MarkCheckbox), findsNothing);
      repository
        ..offline = false
        ..deny = true;
      await tester.tap(find.text('Tekrar dene'));
      await tester.pumpAndSettle();
      await acceptDocuments(tester);
      expect(find.textContaining('Onayınız kaydedilemedi'), findsOneWidget);
      expect(
        tester.widget<MarkCheckbox>(find.byType(MarkCheckbox)).value,
        isTrue,
      );
      expect(repository.recordedConsents, isEmpty);
      repository.deny = false;
      await tester.tap(find.text('Onayla ve devam et'));
      await tester.pumpAndSettle();
      expect(repository.recordedConsents, hasLength(1));
      expect(find.byType(CityCanvasScreen), findsOneWidget);
    },
  );

  testWidgets(
    'pending account can only withdraw marketing even with outdated documents',
    (tester) async {
      final repository = _PendingRegistration()
        ..outdated = true
        ..googleEnabled = true
        ..marketingOffline = true;
      await repository.signInWithGoogle();
      await repository.setMarketingConsent(
        granted: true,
        documentVersion: 'legacy',
      );
      await pumpApp(tester, repository: repository);
      expect(find.textContaining('aşağıdaki üç belgeyi'), findsNothing);
      await tester.tap(find.text('Hesap seçenekleri'));
      await tester.pumpAndSettle();
      repository.marketingOffline = false;
      await tester.tap(find.text('Tekrar dene'));
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
      tester.semantics.tap(
        find.semantics.byLabel('Kampanya ve duyuru bildirimleri'),
      );
      await tester.pumpAndSettle();
      expect(await repository.marketingConsentGranted(), isFalse);
      expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
      expect(repository.recordedConsents, isEmpty);
    },
  );

  testWidgets(
    'pending account can cancel or confirm deletion when status fails',
    (tester) async {
      final repository = _PendingRegistration()
        ..offline = true
        ..googleEnabled = true;
      await repository.signInWithGoogle();
      await pumpApp(tester, repository: repository);
      expect(find.textContaining('aşağıdaki üç belgeyi'), findsNothing);
      await tester.tap(find.text('Hesap seçenekleri'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hesabımı sil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vazgeç'));
      await tester.pumpAndSettle();
      expect(repository.accountCount, 1);
      expect(repository.recordedConsents, isEmpty);
      await tester.tap(find.text('Hesabımı sil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hesabımı sil').last);
      await tester.pumpAndSettle();
      expect(repository.accountCount, 0);
      expect(repository.currentState.isAuthenticated, isFalse);
    },
  );

  testWidgets('a stale deletion dialog cannot remove a new pending account', (
    tester,
  ) async {
    final repository = FakeAuthRepository()..googleEnabled = true;
    await repository.signInWithGoogle();
    await pumpApp(tester, repository: repository);
    await tester.tap(find.text('Hesap seçenekleri'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hesabımı sil'));
    await tester.pumpAndSettle();
    const phone = '+905551112233';
    await repository.startPhoneVerification(phone: phone);
    await repository.verifyPhoneCode(
      phone: phone,
      code: FakeAuthRepository.validCode,
    );
    final second = repository.currentState.user!.id;
    await tester.pumpAndSettle();
    if (find.byType(AlertDialog).evaluate().isNotEmpty) {
      await tester.tap(find.text('Hesabımı sil').last);
      await tester.pumpAndSettle();
    }
    expect(repository.accountCount, 2);
    expect(repository.currentState.user?.id, second);
    expect(repository.recordedConsents, isEmpty);
  });

  testWidgets('outdated documents require update and back signs out', (
    tester,
  ) async {
    final repository = _PendingRegistration()
      ..outdated = true
      ..googleEnabled = true;
    await repository.signInWithGoogle();
    await pumpApp(tester, repository: repository);
    expect(find.textContaining('güncelleyin'), findsOneWidget);
    expect(find.byType(MarkCheckbox), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(repository.currentState.user, isNull);
    expect(repository.recordedConsents, isEmpty);
  });

  for (final dispose in [true, false]) {
    test(
      'late sign-out failure is ignored after ${dispose ? 'dispose' : 'a new login'}',
      () async {
        final repository = _DelayedSignOut();
        addTearDown(repository.dispose);
        final container = ProviderContainer(
          overrides: [authRepositoryProvider.overrideWithValue(repository)],
        );
        await repository.signInWithEmail(
          email: _confirmed.email,
          password: _confirmed.password,
        );
        final operation = container
            .read(authControllerProvider.notifier)
            .signOut();
        await Future<void>.delayed(Duration.zero);
        if (dispose) {
          container.dispose();
        } else {
          addTearDown(container.dispose);
          await repository.signInWithEmail(
            email: _confirmed.email,
            password: _confirmed.password,
          );
          await Future<void>.delayed(Duration.zero);
        }
        repository.revoked.completeError(const AuthFailure.network());
        await operation;
        if (!dispose) {
          expect(
            container.read(authControllerProvider).isAuthenticated,
            isTrue,
          );
        }
      },
    );
  }

  testWidgets(
    'a delayed consent check preserves the pushed verification target',
    (tester) async {
      final repository = _DelayedProof();
      await pumpApp(tester, repository: repository);
      await openAccountDoor(tester);
      await tester.tap(find.text('Kayıt olun'));
      await tester.pumpAndSettle();
      await submitRegistration(tester);
      await tester.enterText(
        find.byType(TextField).first,
        FakeAuthRepository.validCode,
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Onay durumunuz kontrol ediliyor.'), findsOneWidget);
      expect(find.byType(SettingsScreen), findsNothing);
      repository.release.complete();
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
    },
  );

  testWidgets('the emailed code finishes sign-up and returns to Settings', (
    tester,
  ) async {
    await pumpApp(tester);
    await openAccountDoor(tester);
    await tester.tap(find.text('Kayıt olun'));
    await tester.pumpAndSettle();

    await submitRegistration(tester);

    // A wrong code is refused and the field is cleared, so the next
    // attempt starts empty rather than asking the user to delete six
    // digits first.
    await tester.enterText(find.byType(TextField).first, '000000');
    await tester.pumpAndSettle();
    expect(find.textContaining('Kod hatalı'), findsOneWidget);
    expect(find.byType(CityCanvasScreen), findsNothing);

    await tester.enterText(
      find.byType(TextField).first,
      FakeAuthRepository.validCode,
    );
    await tester.pumpAndSettle();

    final decision = auth.recordedConsents['mehmet@example.com'];
    expect(decision?.documentVersion, LegalDocuments.currentVersion);
    expect(decision?.accepted, isTrue);
    expect(await auth.marketingConsentGranted(), isFalse);

    // Verified *and* signed in: the code is the confirmation, so there is
    // nothing left to do on a sign-in form.
    expect(find.text('Ayarlar'), findsWidgets);
    expect(find.text('Mehmet Öztürk'), findsOneWidget);
    expect(auth.currentState.isAuthenticated, isTrue);
  });

  testWidgets('with confirmation switched off, sign-up returns to Settings '
      'without a code screen', (tester) async {
    await pumpApp(tester);
    // What the project looks like while it has no mail sender of its own:
    // Authentication → Providers → Email → Confirm email, off.
    auth.requiresEmailConfirmation = false;

    await openAccountDoor(tester);
    await tester.tap(find.text('Kayıt olun'));
    await tester.pumpAndSettle();

    await submitRegistration(tester);

    expect(find.text('E-postanızı doğrulayın'), findsNothing);
    expect(find.text('Ayarlar'), findsWidgets);
    expect(find.text('Mehmet Öztürk'), findsOneWidget);
    expect(auth.currentState.isAuthenticated, isTrue);
    expect(
      auth.sentCodes,
      isEmpty,
      reason: 'nothing should be sent when nothing needs confirming',
    );

    // The consent record is written either way — it is not a side effect
    // of the verification step.
    expect(
      auth.recordedConsents['mehmet@example.com']?.documentVersion,
      LegalDocuments.currentVersion,
    );
  });

  final settingsTarget = Uri(
    path: AppRoutes.settings,
    queryParameters: {'q': 'Mersin & Tarsus', 'k': 'a+b'},
    fragment: 'şehir seçimi',
  ).toString();

  testWidgets('registration target survives nested query, fragment and edits '
      'during submission', (tester) async {
    final repository = _DelayedSignUp();
    await pumpApp(tester, repository: repository);
    await openPath(tester, AppRoutes.signInPathReturningTo(settingsTarget));
    await tester.tap(find.text('Kayıt olun'));
    await tester.pumpAndSettle();
    await submitRegistration(tester, waitForResult: false);
    await tester.enterText(find.byType(TextField).at(1), 'other@example.com');
    repository.submitted.complete();
    await tester.pumpAndSettle();
    final verify = tester.widget<VerifyCodeScreen>(
      find.byType(VerifyCodeScreen),
    );
    expect(verify.destination, 'mehmet@example.com');
    expect(verify.returnTo, settingsTarget);
    await tester.enterText(
      find.byType(TextField).first,
      FakeAuthRepository.validCode,
    );
    await tester.pumpAndSettle();
    final settings = tester.element(find.byType(SettingsScreen));
    expect(GoRouterState.of(settings).uri.toString(), settingsTarget);
  });

  testWidgets('a late registration response cannot replace sign-in after '
      'the user goes back', (tester) async {
    final repository = _DelayedSignUp();
    await pumpApp(tester, repository: repository);
    await openAccountDoor(tester);
    await tester.tap(find.text('Kayıt olun'));
    await tester.pumpAndSettle();
    await submitRegistration(tester, waitForResult: false);
    await tester.tap(find.text('Giriş yap'));
    await tester.pump();
    repository.submitted.complete();
    await tester.pumpAndSettle();

    expect(find.byType(VerifyCodeScreen), findsNothing);
    final login = tester.widget<SignInScreen>(find.byType(SignInScreen));
    expect(login.returnTo, AppRoutes.settings);
  });

  for (final target in [
    null,
    'https://example.com/bad',
    '//example.com/bad',
    '/kayit?from=%2F',
  ]) {
    testWidgets('registration target falls back to home for $target', (
      tester,
    ) async {
      await pumpApp(tester);
      auth.requiresEmailConfirmation = false;
      await openPath(
        tester,
        target == null
            ? AppRoutes.signUp
            : '/kayit?from=${Uri.encodeQueryComponent(target)}',
      );
      await submitRegistration(tester);
      expect(auth.currentState.isAuthenticated, isTrue);
      expect(find.byType(CityCanvasScreen), findsOneWidget);
    });
  }

  testWidgets('large type leaves space for the recipient and pending code', (
    tester,
  ) async {
    final repository = _PendingCode();
    await pumpApp(tester, repository: repository);
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 2.16;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const email = 'deneme@example.com';
    await openPath(
      tester,
      AppRoutes.verifyCodePath(channel: 'eposta', destination: email),
    );
    final address = tester.getRect(find.text(email));
    final change = tester.getRect(find.text('Değiştir'));
    expect(change.top, greaterThanOrEqualTo(address.bottom));
    final resend = find.textContaining('Yeni kod gönder (');
    expect(
      tester.renderObject<RenderParagraph>(resend).didExceedMaxLines,
      isFalse,
    );
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    addTearDown(tester.view.resetViewInsets);
    await tester.enterText(find.byType(EditableText).first, '123456');
    await tester.pump();
    expect(find.text('Kod doğrulanıyor…'), findsOneWidget);
    expect(tester.takeException(), isNull);
    repository.response.completeError(const AuthFailure.invalidCode());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('registration target survives a direct link, changing email '
      'and switching to sign-in', (tester) async {
    await pumpApp(tester);
    await openPath(
      tester,
      '/kayit?from=${Uri.encodeQueryComponent(settingsTarget)}',
    );
    await submitRegistration(tester);
    await tester.tap(find.text('Değiştir'));
    await tester.pumpAndSettle();
    expect(find.byType(SignUpScreen), findsOneWidget);
    await tester.tap(find.text('Giriş yap'));
    await tester.pumpAndSettle();
    final login = tester.widget<SignInScreen>(find.byType(SignInScreen));
    expect(login.returnTo, settingsTarget);
  });

  testWidgets('registration target survives missing address and verification '
      'back without a stack', (tester) async {
    await pumpApp(tester);
    for (final label in ['Giriş ekranına dön', 'Geri']) {
      await openPath(
        tester,
        AppRoutes.verifyCodePath(
          channel: 'eposta',
          destination: '',
          returnTo: settingsTarget,
        ),
      );
      await tester.tap(
        label == 'Geri' ? find.bySemanticsLabel(label) : find.text(label),
      );
      await tester.pumpAndSettle();
      final login = tester.widget<SignInScreen>(find.byType(SignInScreen));
      expect(login.returnTo, settingsTarget);
    }
  });

  testWidgets('registration target follows phone sign-up, change number and '
      'returning to email', (tester) async {
    await pumpApp(tester);
    await openAccountDoor(tester);
    await tester.tap(find.text('Kayıt olun'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Telefon ile giriş yapın'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '0555 111 22 33');
    await tester.tap(find.byType(MarkCheckbox).first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PulseButton, 'Kod gönderin'));
    await tester.pumpAndSettle();
    final verify = tester.widget<VerifyCodeScreen>(
      find.byType(VerifyCodeScreen),
    );
    expect(verify.returnTo, AppRoutes.settings);
    await tester.tap(find.text('Değiştir'));
    await tester.pumpAndSettle();
    final phone = tester.widget<PhoneSignInScreen>(
      find.byType(PhoneSignInScreen),
    );
    expect(phone.returnTo, AppRoutes.settings);
    await tester.tap(find.text('E-posta ile devam edin'));
    await tester.pumpAndSettle();
    final login = tester.widget<SignInScreen>(find.byType(SignInScreen));
    expect(login.returnTo, AppRoutes.settings);
  });

  testWidgets('registration target survives Google session arrival', (
    tester,
  ) async {
    final browser = _BrowserSignIn()..googleEnabled = true;
    await pumpApp(tester, repository: browser);
    await openAccountDoor(tester);
    await tester.tap(find.text('Kayıt olun'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Google ile giriş yapın'));
    await tester.pumpAndSettle();
    expect(browser.launched, isTrue);
    expect(find.byType(SignUpScreen), findsOneWidget);
    await browser.completeSignIn();
    await tester.pumpAndSettle();
    expect(find.text('Belgeleri inceleyin'), findsOneWidget);
    expect(find.byType(SettingsScreen), findsNothing);
    expect(browser.recordedConsents, isEmpty);
    await tester.tap(find.widgetWithText(PulseButton, 'Onayla ve devam et'));
    await tester.pumpAndSettle();
    expect(
      find.text('Devam edebilmek için bu onay gereklidir.'),
      findsOneWidget,
    );
    for (final label in [
      'Kullanım Koşulları',
      'Gizlilik Politikası',
      'KVKK Aydınlatma Metni',
    ]) {
      tester.semantics.tap(find.semantics.byLabel(label));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('hukuki incelemeden geçmemiştir'),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
    await acceptDocuments(tester);
    expect(
      browser.recordedConsents.values.single.documentVersion,
      LegalDocuments.currentVersion,
    );
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('Google Kullanıcısı'), findsOneWidget);
  });

  testWidgets('signing in with an unconfirmed address goes straight to the '
      'code screen instead of an error', (tester) async {
    await pumpApp(tester);
    await openAccountDoor(tester);
    await tester.tap(find.text('Kayıt olun'));
    await tester.pumpAndSettle();

    await submitRegistration(tester);

    // Leave without verifying — the back arrow is the way out, and
    // pushReplacement means it lands on sign-in rather than on a sign-up
    // form for an account that now exists.
    await tester.tap(find.bySemanticsLabel('Geri'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'mehmet@example.com');
    await tester.enterText(find.byType(TextField).last, 'CokGuclu2026');
    await tester.pump();
    await tester.tap(find.widgetWithText(PulseButton, 'Giriş yapın'));
    await tester.pumpAndSettle();

    expect(find.text('E-postanızı doğrulayın'), findsOneWidget);
    expect(
      auth.sentCodes['mehmet@example.com'],
      isNotNull,
      reason: 'a fresh code should be on its way, not just a screen',
    );
  });

  Future<_DelayedResend> startResend(
    WidgetTester tester, {
    bool smallScreen = false,
  }) async {
    final repository = _DelayedResend();
    await pumpApp(tester, repository: repository);
    await openAccountDoor(tester);
    if (smallScreen) {
      tester.view.physicalSize = const Size(320, 568);
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
    }
    await tester.enterText(find.byType(TextField).first, _unconfirmed.email);
    await tester.enterText(find.byType(TextField).last, _unconfirmed.password);
    tester.view.viewInsets = const FakeViewPadding(bottom: 230);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    final submit = find.widgetWithText(PulseButton, 'Giriş yapın');
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.tap(submit);
    tester.view.resetViewInsets();
    await tester.pump();
    expect(repository.attempts, [_unconfirmed.email]);
    return repository;
  }

  for (final failure in const [
    AuthFailure.network(),
    AuthFailure.rateLimited(),
  ]) {
    testWidgets('confirmation resend handles ${failure.runtimeType} and '
        'allows a manual retry', (tester) async {
      final repository = await startResend(tester, smallScreen: true);
      repository.firstSend.completeError(failure);
      await tester.pumpAndSettle();

      expect(find.byType(SignInScreen), findsOneWidget);
      expect(find.byType(VerifyCodeScreen), findsNothing);
      expect(find.text(authFailureMessage(failure)), findsOneWidget);
      final notice = tester.getRect(find.byType(FlashNotice));
      expect(notice.top, greaterThanOrEqualTo(0));
      expect(notice.bottom, lessThanOrEqualTo(tester.view.physicalSize.height));
      expect(repository.currentState.isAuthenticated, isFalse);
      expect(repository.sentCodes, isEmpty);
      expect(repository.attempts, [_unconfirmed.email]);
      final fields = tester.widgetList<TextField>(find.byType(TextField));
      expect(fields.first.controller!.text, _unconfirmed.email);
      expect(fields.last.controller!.text, _unconfirmed.password);

      final retry = find.widgetWithText(PulseButton, 'Giriş yapın');
      await tester.ensureVisible(retry);
      await tester.pumpAndSettle();
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(repository.attempts, [_unconfirmed.email, _unconfirmed.email]);
      expect(repository.sentCodes, contains(_unconfirmed.email));
      final verify = tester.widget<VerifyCodeScreen>(
        find.byType(VerifyCodeScreen),
      );
      expect(verify.destination, _unconfirmed.email);
      expect(verify.returnTo, AppRoutes.settings);
    });
  }

  testWidgets('confirmation resend keeps the submitted address when the '
      'field changes mid-request', (tester) async {
    final repository = await startResend(tester);
    await tester.enterText(find.byType(TextField).first, 'other@example.com');
    repository.firstSend.complete();
    await tester.pumpAndSettle();

    final verify = tester.widget<VerifyCodeScreen>(
      find.byType(VerifyCodeScreen),
    );
    expect(verify.destination, _unconfirmed.email);
    expect(repository.sentCodes.keys, [_unconfirmed.email]);
  });

  testWidgets('confirmation resend can fail after leaving sign-in', (
    tester,
  ) async {
    final repository = await startResend(tester);
    tester.element(find.byType(SignInScreen)).go(AppRoutes.home);
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen, skipOffstage: false), findsNothing);

    repository.firstSend.completeError(const AuthFailure.network());
    await tester.pumpAndSettle();
    expect(find.byType(CityCanvasScreen), findsOneWidget);
    expect(repository.currentState.isAuthenticated, isFalse);
  });

  testWidgets('a phone number signs a new user in through the code screen', (
    tester,
  ) async {
    await pumpApp(tester);
    await openAccountDoor(tester);

    await tester.tap(find.bySemanticsLabel('Telefon ile giriş yapın'));
    await tester.pumpAndSettle();
    expect(find.text('Telefonla devam edin'), findsOneWidget);

    // The mandatory consent is refused first: this screen can create an
    // account, so §12 applies to it exactly as it does to the email form.
    await tester.enterText(find.byType(TextField).first, '0555 111 22 33');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PulseButton, 'Kod gönderin'));
    await tester.pumpAndSettle();
    expect(
      find.text('Devam edebilmek için bu onay gereklidir.'),
      findsOneWidget,
    );
    expect(auth.sentCodes, isEmpty, reason: 'no code before consent');

    await tester.tap(find.byType(MarkCheckbox).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1), 'Zeynep Kaya');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PulseButton, 'Kod gönderin'));
    await tester.pumpAndSettle();

    // However the number was typed, it reaches the provider in E.164.
    expect(find.text('Numaranızı doğrulayın'), findsOneWidget);
    expect(auth.sentCodes['+905551112233'], FakeAuthRepository.validCode);

    await tester.enterText(
      find.byType(TextField).first,
      FakeAuthRepository.validCode,
    );
    await tester.pumpAndSettle();

    expect(auth.currentState.isAuthenticated, isTrue);
    expect(
      auth.recordedConsents['+905551112233']?.documentVersion,
      LegalDocuments.currentVersion,
    );
    expect(
      auth.currentState.user?.displayName,
      'Zeynep Kaya',
      reason: 'the name given on first sign-in should be the account name',
    );
  });

  testWidgets('a landline is refused before any code is sent', (tester) async {
    await pumpApp(tester);
    await openAccountDoor(tester);
    await tester.tap(find.bySemanticsLabel('Telefon ile giriş yapın'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, '0212 111 22 33');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(MarkCheckbox).first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PulseButton, 'Kod gönderin'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Cep telefonu numaranızı girin'), findsWidgets);
    expect(auth.sentCodes, isEmpty);
  });

  testWidgets(
    'Apple checks availability and verifies consent before returning',
    (tester) async {
      await pumpApp(tester);
      await openAccountDoor(tester);
      final apple = find.bySemanticsLabel('Apple ile giriş yapın');
      await tester.tap(apple);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Apple ile giriş şu anda kullanılamıyor'),
        findsOneWidget,
      );
      auth.appleEnabled = true;
      await tester.tap(apple);
      await tester.pumpAndSettle();
      await acceptDocuments(tester);
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.text('Apple Kullanıcısı'), findsOneWidget);
    },
  );

  testWidgets('Google says it is unavailable rather than failing silently', (
    tester,
  ) async {
    await pumpApp(tester);
    await openAccountDoor(tester);

    await tester.tap(find.bySemanticsLabel('Google ile giriş yapın'));
    await tester.pumpAndSettle();

    expect(find.textContaining('kullanılamıyor'), findsOneWidget);
    expect(auth.currentState.isAuthenticated, isFalse);
  });

  Future<void> requestResetCode(WidgetTester tester) async {
    await tester.tap(find.text('Şifremi unuttum'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'ayse@example.com');
    await tester.pump();
    await tester.tap(find.widgetWithText(PulseButton, 'Sıfırlama kodu gönder'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(PulseButton, 'Kodu girin'));
    await tester.pumpAndSettle();
    expect(find.text('Kodu girin'), findsWidgets);
  }

  Future<void> enterResetCode(WidgetTester tester) async {
    await tester.enterText(
      find.byType(TextField).first,
      FakeAuthRepository.validCode,
    );
    await tester.pumpAndSettle();
  }

  // A recovery link can establish the session without a code screen.
  Future<void> recoverSession() async {
    await auth.sendPasswordReset(_confirmed.email);
    await auth.verifyPasswordResetCode(
      email: _confirmed.email,
      code: FakeAuthRepository.validCode,
    );
  }

  testWidgets('password recovery overrides the root sign-in return target', (
    tester,
  ) async {
    await pumpApp(tester);
    await openPath(tester, AppRoutes.signInPathReturningTo(settingsTarget));
    await requestResetCode(tester);

    await tester.enterText(find.byType(TextField).first, '000000');
    await tester.pumpAndSettle();
    expect(auth.currentState.isAuthenticated, isFalse);
    expect(find.byType(VerifyCodeScreen), findsOneWidget);
    expect(
      find.text(authFailureMessage(const AuthFailure.invalidCode())),
      findsOneWidget,
    );
    await enterResetCode(tester);

    final router = GoRouter.of(tester.element(find.byType(Navigator)));
    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      AppRoutes.newPassword,
    );
    expect(find.text('Yeni şifrenizi belirleyin'), findsOneWidget);
    expect(find.byType(SettingsScreen), findsNothing);

    await tester.tap(find.byType(Checkbox));
    await tester.enterText(find.byType(TextField).first, 'YeniSifre2026');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PulseButton, 'Şifremi güncelleyin'));
    await tester.pumpAndSettle();
    expect(auth.signedOutEverywhere, isFalse);
    expect(auth.currentState.isAuthenticated, isTrue);
    expect(find.byType(CityCanvasScreen), findsOneWidget);
  });

  testWidgets('recovery sign-out choice has an accessible 44px tap target', (
    tester,
  ) async {
    await pumpApp(tester);
    await recoverSession();
    await tester.pumpAndSettle();

    final choice = find.bySemanticsLabel(RegExp('Diğer tüm cihazlardan çıkış'));
    expect(
      tester.getSemantics(choice),
      containsSemantics(hasTapAction: true, isChecked: true),
    );
    // The checkbox glyph only occupies part of its 44 × 44 target.
    await tester.tapAt(tester.getTopLeft(choice) + const Offset(43, 43));
    await tester.pumpAndSettle();
    expect(tester.getSemantics(choice), containsSemantics(isChecked: false));
  });

  testWidgets('recovery takes over a signed-in session until local cancel', (
    tester,
  ) async {
    final repository = _DelayedSignOut();
    await pumpApp(tester, repository: repository);
    await auth.signInWithEmail(
      email: _confirmed.email,
      password: _confirmed.password,
    );
    await openPath(tester, AppRoutes.settings);
    expect(find.byType(SettingsScreen), findsOneWidget);
    await recoverSession();
    await tester.pumpAndSettle();
    expect(find.text('Yeni şifrenizi belirleyin'), findsOneWidget);

    for (final target in [
      AppRoutes.home,
      AppRoutes.settings,
      AppRoutes.signIn,
    ]) {
      await openPath(tester, target);
      expect(find.text('Yeni şifrenizi belirleyin'), findsOneWidget);
    }

    await tester.tap(find.bySemanticsLabel('Geri'));
    await tester.pumpAndSettle();
    expect(auth.currentState.isAuthenticated, isFalse);
    expect(auth.signedOutEverywhere, isFalse);
    repository.revoked.complete();
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
    await auth.signInWithEmail(
      email: _confirmed.email,
      password: _confirmed.password,
    );
    await tester.pumpAndSettle();
    expect(find.byType(CityCanvasScreen), findsOneWidget);
  });

  testWidgets(
    'recovery during splash waits for launch and handles system back',
    (
      tester,
    ) async {
      await pumpApp(tester, resolveSession: false);
      await recoverSession();
      await tester.pump();
      expect(find.byType(SplashScreen), findsOneWidget);
      expect(find.byType(CityCanvasScreen), findsNothing);

      await tester.pumpAndSettle();
      expect(find.text('Yeni şifrenizi belirleyin'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(auth.currentState.isAuthenticated, isFalse);
      expect(auth.signedOutEverywhere, isFalse);
      expect(find.byType(SignInScreen), findsOneWidget);
    },
  );

  testWidgets('back cannot race password submission and a failed update '
      'keeps recovery active', (tester) async {
    final repository = _DelayedReset();
    await pumpApp(tester, repository: repository);
    await recoverSession();
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'YeniSifre2026');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PulseButton, 'Şifremi güncelleyin'));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(auth.currentState.isAuthenticated, isTrue);

    repository.update.completeError(const AuthFailure.network());
    await tester.pumpAndSettle();
    expect(
      find.text(authFailureMessage(const AuthFailure.network())),
      findsOneWidget,
    );
    await openPath(tester, AppRoutes.home);
    expect(find.text('Yeni şifrenizi belirleyin'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Geri'));
    await tester.pumpAndSettle();
    expect(auth.currentState.isAuthenticated, isFalse);
    expect(auth.signedOutEverywhere, isFalse);
  });

  testWidgets('late global sign-out failure is visible on the sign-in screen', (
    tester,
  ) async {
    final repository = _DelayedSignOut();
    await pumpApp(tester, repository: repository);
    await recoverSession();
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'YeniSifre2026');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PulseButton, 'Şifremi güncelleyin'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
    repository.revoked.completeError(const AuthFailure.network());
    await tester.pumpAndSettle();
    expect(
      find.textContaining('diğer cihazlardan çıkış doğrulanamadı'),
      findsOneWidget,
    );
  });

  testWidgets('session expiry never sends the next login back to recovery', (
    tester,
  ) async {
    await pumpApp(tester);
    await recoverSession();
    await tester.pumpAndSettle();
    await auth.signOut();
    await tester.pumpAndSettle();
    final signIn = tester.widget<SignInScreen>(find.byType(SignInScreen));
    expect(signIn.returnTo, isNull);
  });

  testWidgets('a forgotten password can actually be changed: code, new '
      'password, signed out everywhere', (tester) async {
    await pumpApp(tester);
    await openAccountDoor(tester);
    await requestResetCode(tester);
    await enterResetCode(tester);

    // The code alone must not let anyone into the app: it opens a window
    // for setting a password and nothing else.
    expect(find.text('Yeni şifrenizi belirleyin'), findsOneWidget);
    expect(find.byType(CityCanvasScreen), findsNothing);

    await tester.enterText(find.byType(TextField).first, 'YeniSifre2026');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PulseButton, 'Şifremi güncelleyin'));
    await tester.pumpAndSettle();

    // Ticked by default, so the other sessions are gone (§1.11) and this
    // device is back at sign-in rather than inside on a session that was
    // reached without a password.
    expect(auth.signedOutEverywhere, isTrue);
    expect(auth.currentState.isAuthenticated, isFalse);
    expect(find.byType(SignInScreen), findsOneWidget);

    // And the new password is the one that works now.
    await auth.signInWithEmail(
      email: 'ayse@example.com',
      password: 'YeniSifre2026',
    );
    expect(auth.currentState.isAuthenticated, isTrue);
  });

  testWidgets('deleting the account removes it and leaves the app as a '
      'guest', (tester) async {
    await pumpApp(tester);
    await auth.signInWithEmail(
      email: 'ayse@example.com',
      password: 'CokGuclu2026',
    );
    await tester.pumpAndSettle();
    await openAccountDoor(tester);

    await tester.tap(find.text('Hesabım'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Hesabımı sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hesabımı sil'));
    await tester.pumpAndSettle();

    // §4: the dialogue has to say what goes with the account, not just ask.
    expect(find.textContaining('yorumlarınız'), findsOneWidget);
    expect(find.textContaining('geri alınamaz'), findsOneWidget);

    // The screen's own link and the dialogue's confirm button carry the
    // same words; the dialogue's is the later one in the tree.
    await tester.tap(find.widgetWithText(TextButton, 'Hesabımı sil').last);
    await tester.pumpAndSettle();

    expect(auth.accountCount, 0);
    expect(auth.currentState.isAuthenticated, isFalse);
    expect(find.byType(CityCanvasScreen), findsOneWidget);
  });

  testWidgets('an account created through Google deletes like any other', (
    tester,
  ) async {
    await pumpApp(tester);
    // No password is ever set on this account, which is the whole point:
    // deletion must not be reachable only through the email path.
    auth.googleEnabled = true;
    await auth.signInWithGoogle();
    await tester.pumpAndSettle();
    await acceptDocuments(tester);
    final before = auth.accountCount;

    await openAccountDoor(tester);
    await tester.tap(find.text('Hesabım'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Hesabımı sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hesabımı sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Hesabımı sil').last);
    await tester.pumpAndSettle();

    expect(auth.accountCount, before - 1);
    expect(auth.currentState.isAuthenticated, isFalse);
    expect(find.byType(CityCanvasScreen), findsOneWidget);
  });

  testWidgets('signing up with an address that already has an account says '
      'so and offers the way in', (tester) async {
    await pumpApp(tester);
    // The project as it is configured today: confirmation off, so the
    // server answers a repeat sign-up with an error instead of silently
    // re-sending.
    auth.requiresEmailConfirmation = false;

    await openAccountDoor(tester);
    await tester.tap(find.text('Kayıt olun'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'Ayşe Yılmaz');
    await tester.enterText(find.byType(TextField).at(1), 'ayse@example.com');
    await tester.enterText(find.byType(TextField).at(2), 'CokGuclu2026');
    await tester.pump();
    await tester.tap(find.byType(MarkCheckbox).first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PulseButton, 'Hesap oluşturun'));
    await tester.pumpAndSettle();

    // Not a support code. The message names the reason and the button
    // beside it does the thing the reason implies.
    expect(find.textContaining('hesap zaten var'), findsOneWidget);
    expect(find.widgetWithText(PulseButton, 'Giriş yapın'), findsOneWidget);
    expect(auth.accountCount, 1, reason: 'no second account was created');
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

    await openAccountDoor(tester);
    expect(find.text('Ayşe Yılmaz'), findsOneWidget);

    await tester.tap(find.text('Hesabım'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Çıkış yap').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Çıkış yap').first);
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
    // Still on the splash — and the assertion is the splash's presence
    // rather than the absence of CityCanvasScreen, because the launch portal
    // deliberately builds the screen it is about to open onto behind
    // itself. Before it did, a returning user watched the portal reveal
    // the first intro slide and then cut away from it.
    expect(find.byType(SplashScreen), findsOneWidget);

    await auth.resolveStoredSession();
    await tester.pumpAndSettle();

    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(CityCanvasScreen), findsOneWidget);
  });

  testWidgets('a guarded deep link cannot smuggle an off-site return target', (
    tester,
  ) async {
    await pumpApp(tester);
    final context = tester.element(find.byType(CityCanvasScreen));

    // Sign in with a hostile ?from=, then confirm the user lands at home.
    GoRouter.of(context).go(
      AppRoutes.signInPathReturningTo('https://evil.example/steal'),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'ayse@example.com');
    await tester.enterText(find.byType(TextField).last, 'CokGuclu2026');
    await tester.pump();
    await tester.tap(find.widgetWithText(PulseButton, 'Giriş yapın'));
    await tester.pumpAndSettle();

    expect(find.byType(CityCanvasScreen), findsOneWidget);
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
