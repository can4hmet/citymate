import 'dart:async';

import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/application/second_factor_provider.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/auth/domain/second_factor.dart';
import 'package:citymate/features/auth/presentation/screens/second_factor_screen.dart';
import 'package:citymate/features/settings/presentation/screens/preference_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

const _title = 'İki adımlı doğrulama';
const _manual = 'TESTONLY';
const _user = AppUser(
  id: 'test',
  displayName: 'Ada',
  accountType: AccountType.user,
  isEmailConfirmed: true,
);
final _first = AuthenticatorDevice(
  id: 'first',
  createdAt: DateTime(2026, 5, 4),
);
final _backup = AuthenticatorDevice(
  id: 'backup',
  createdAt: DateTime(2026, 6, 3),
);

AuthState _session({bool challenge = false}) => AuthState.authenticated(
  _user,
  sessionKey: Object(),
  registration: RegistrationStatus.accepted,
  requiresSecondFactor: challenge,
);

class _Auth extends AuthController {
  _Auth(this.initial);
  final AuthState initial;
  int exits = 0;

  @override
  AuthState build() => initial;

  AuthState get current => state;
  set current(AuthState next) => state = next;

  @override
  Future<void> signOut() async {
    exits++;
    state = const AuthState.guest();
  }
}

class _Factors implements SecondFactorRepository {
  List<AuthenticatorDevice> list = [];
  final keys = <Object>[];
  final verified = <String>[];
  final removed = <String>[];
  int enrollments = 0;
  SecondFactorFailure? failure;
  Completer<void>? hold;

  Future<void> _check(Object key) async {
    keys.add(key);
    await hold?.future;
    if (failure case final error?) throw error;
  }

  @override
  Future<List<AuthenticatorDevice>> devices(Object sessionKey) async {
    await _check(sessionKey);
    return List.of(list);
  }

  @override
  Future<AuthenticatorSetup> enroll(Object sessionKey) async {
    enrollments++;
    await _check(sessionKey);
    return AuthenticatorSetup(
      id: list.isEmpty ? 'first' : 'backup',
      qrSvg: '<svg viewBox="0 0 1 1"><rect width="1" height="1"/></svg>',
      secret: _manual,
    );
  }

  @override
  Future<void> remove(
    Object sessionKey,
    String id, {
    required Set<String> confirmedDevices,
  }) async {
    if (list.length != confirmedDevices.length ||
        !list.every((d) => confirmedDevices.contains(d.id))) {
      throw SecondFactorFailure.changed;
    }
    removed.add(id);
    await _check(sessionKey);
    list.removeWhere((item) => item.id == id);
  }

  @override
  Future<void> verify(Object sessionKey, String id, String code) async {
    verified.add(id);
    await _check(sessionKey);
    if (code != '123456') throw SecondFactorFailure.invalid;
    if (!list.any((item) => item.id == id)) {
      list.add(id == 'first' ? _first : _backup);
    }
  }
}

void main() {
  late _Auth auth;
  late _Factors factors;
  final add = find.text('Doğrulayıcı ekle');
  final spare = find.text('Yedek doğrulayıcı ekle');
  final showKey = find.text('Kurulum anahtarını göster');
  final submit = find.text('Kontrol et');
  final field = find.byType(TextField);
  final lost = find.text('Cihazıma erişemiyorum');
  final back = find.byTooltip('Geri');

  setUp(() {
    factors = _Factors();
    EditableText.debugDeterministicCursor = true;
    addTearDown(() => EditableText.debugDeterministicCursor = false);
  });

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> show(
    WidgetTester tester, {
    bool small = false,
    bool challenge = false,
    bool guest = false,
  }) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    if (small) {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
    }
    auth = _Auth(
      guest ? const AuthState.guest() : _session(challenge: challenge),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(() => auth),
          secondFactorProvider.overrideWithValue(factors),
        ],
        child: MaterialApp(
          theme: small ? AppTheme.dark() : AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(small ? 1.8 : 1),
              disableAnimations: small,
              viewInsets: small ? const EdgeInsets.only(bottom: 220) : null,
            ),
            child: child!,
          ),
          home: challenge
              ? const SecondFactorScreen()
              : const PreferencePage(section: Preference.privacy),
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (!challenge && !guest) {
      expect(factors.keys, isEmpty);
      await tap(tester, find.text(_title));
    }
  }

  Future<void> enter(WidgetTester tester, [String value = '123456']) async {
    await tester.enterText(field, value);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'guest sees a sign-in prompt, restricted sessions cannot enroll',
    (tester) async {
      await show(tester, guest: true);
      expect(find.text(_title), findsOneWidget);
      expect(find.text('Giriş yapın'), findsOneWidget);
      auth.current = _session(challenge: true);
      await tester.pumpAndSettle();
      expect(find.text('Hesap doğrulaması gerekli'), findsOneWidget);
      auth.current = const AuthState.authenticated(
        _user,
        requiresPasswordReset: true,
      );
      await tester.pumpAndSettle();
      expect(find.text('Hesap doğrulaması gerekli'), findsOneWidget);
      expect(factors.keys, isEmpty);
    },
  );

  testWidgets(
    'pair explicitly, hide secrets on background, confirm the two devices separately',
    (tester) async {
      await show(tester);
      expect(factors.enrollments, 0);
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await tap(tester, add);
      expect(find.byType(SvgPicture), findsOneWidget);
      expect(find.text(_manual), findsNothing);
      await tap(tester, showKey);
      expect(find.text(_manual), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(_manual)), findsNothing);
      await enter(tester);
      expect(factors.verified, isEmpty);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpAndSettle();
      expect(find.byType(SvgPicture), findsNothing);
      expect(find.text(_manual), findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text(_manual), findsNothing);
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      await enter(tester, '000000');
      await tap(tester, submit);
      expect(find.textContaining('Kod hatalı'), findsOneWidget);
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      await enter(tester);
      await tap(tester, submit);
      expect(find.text('Ana doğrulayıcı'), findsOneWidget);
      expect(find.textContaining('erişimini kaybedebilirsin'), findsOneWidget);
      expect(find.text(_manual), findsNothing);
      await tap(tester, spare);
      await enter(tester);
      await tap(tester, submit);
      expect(factors.enrollments, 2);
      expect(factors.verified, ['first', 'first', 'backup']);
      expect(find.text('Yedek doğrulayıcı'), findsOneWidget);
      expect(spare, findsNothing);
      expect(add, findsNothing);
      expect(factors.keys, everyElement(same(auth.current.sessionKey)));
    },
  );

  testWidgets('cancel pairing and double tap do not silently add devices', (
    tester,
  ) async {
    await show(tester);
    final hold = factors.hold = Completer<void>();
    await tester.tap(add);
    await tester.tap(add);
    await tester.pump();
    expect(factors.enrollments, 1);
    hold.complete();
    await tester.pumpAndSettle();
    await tap(tester, showKey);
    await tap(tester, back);
    expect(find.text(_manual), findsNothing);
    expect(add, findsOneWidget);
    expect(factors.removed, isEmpty);
    expect(factors.verified, isEmpty);
  });

  testWidgets(
    'a changed backup requires fresh confirmation for the last device',
    (tester) async {
      factors.list = [_first, _backup];
      await show(tester);
      await tap(tester, find.text('Ana doğrulayıcı'));
      factors.list.removeLast();
      await tap(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Kaldır'),
        ),
      );
      expect(factors.removed, isEmpty);
      expect(find.textContaining('liste', findRichText: true), findsWidgets);
      await tap(tester, find.text('Tekrar dene'));
      await tap(tester, find.text('Ana doğrulayıcı'));
      expect(
        find.textContaining('iki adımlı doğrulama kapanacak'),
        findsOneWidget,
      );
      await tap(tester, find.text('Vazgeç'));
      expect(factors.removed, isEmpty);
    },
  );

  testWidgets('remove lost device, cancel or confirm disabling the last one', (
    tester,
  ) async {
    factors.list = [_first, _backup];
    await show(tester);
    await tap(tester, find.text('Ana doğrulayıcı'));
    final confirm = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Kaldır'),
    );
    await tap(tester, confirm);
    expect(factors.removed, ['first']);
    expect(spare, findsOneWidget);
    await tap(tester, find.text('Ana doğrulayıcı'));
    expect(
      find.textContaining('iki adımlı doğrulama kapanacak'),
      findsOneWidget,
    );
    await tap(tester, find.text('Vazgeç'));
    expect(factors.removed, ['first']);
    await tap(tester, find.text('Ana doğrulayıcı'));
    await tap(tester, confirm);
    expect(factors.removed, ['first', 'backup']);
    expect(add, findsOneWidget);
  });

  testWidgets(
    'stale response and removal dialog cannot cross same-user sign-ins',
    (tester) async {
      factors.list = [_first];
      await show(tester);
      await tap(tester, find.text('Ana doğrulayıcı'));
      auth.current = _session();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(factors.removed, isEmpty);
      await tap(tester, find.text(_title));
      final hold = factors.hold = Completer<void>();
      await tester.tap(spare);
      await tester.pump();
      auth.current = _session();
      await tester.pumpAndSettle();
      hold.complete();
      await tester.pumpAndSettle();
      expect(showKey, findsNothing);
      expect(find.byType(SvgPicture), findsNothing);
      expect(find.text('Gizlilik ve güvenlik'), findsOneWidget);
    },
  );

  testWidgets(
    'challenge cannot self-unlock, backup must be verified explicitly',
    (tester) async {
      factors.list = [_first, _backup];
      await show(tester, challenge: true);
      await enter(tester);
      expect(factors.verified, isEmpty);
      await tap(tester, lost);
      expect(find.text('Yedek doğrulayıcı'), findsOneWidget);
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      await enter(tester);
      final point = tester.getCenter(submit);
      final hold = factors.hold = Completer<void>();
      await tester.tap(submit);
      await tester.tapAt(point);
      await tester.pump();
      await tester.binding.handlePopRoute();
      expect(auth.exits, 0);
      expect(factors.verified, ['backup']);
      hold.complete();
      await tester.pumpAndSettle();
      expect(find.byType(SecondFactorScreen), findsOneWidget);
      expect(factors.keys, everyElement(same(auth.current.sessionKey)));
      auth.current = _session();
      await tester.pumpAndSettle();
      expect(field, findsNothing);
    },
  );

  testWidgets(
    'recovery without a backup requires the authenticator, back signs out',
    (tester) async {
      factors.list = [_first];
      await show(tester, challenge: true, small: true);
      await tap(tester, lost);
      expect(
        find.textContaining('Yedek doğrulayıcı kayıtlı değil'),
        findsOneWidget,
      );
      expect(factors.verified, isEmpty);
      await enter(tester, '987654');
      await tap(tester, submit);
      expect(find.textContaining('Kod hatalı'), findsOneWidget);
      expect(factors.verified, ['first']);
      await tap(tester, back);
      expect(auth.exits, 1);
      expect(field, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('challenge reloads on a new session and discards late errors', (
    tester,
  ) async {
    factors.list = [_first];
    await show(tester, challenge: true);
    final hold = factors.hold = Completer<void>();
    await enter(tester, '987654');
    await tester.tap(submit);
    await tester.pump();
    factors.hold = null;
    auth.current = _session(challenge: true);
    await tester.pumpAndSettle();
    hold.complete();
    await tester.pumpAndSettle();
    expect(factors.keys.last, isNot(same(factors.keys.first)));
    expect(find.textContaining('Kod hatalı'), findsNothing);
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(auth.exits, 1);
  });

  testWidgets('offline, retry, no device and rate limits never unlock', (
    tester,
  ) async {
    factors.failure = SecondFactorFailure.network;
    await show(tester, challenge: true);
    final retry = find.text('Tekrar dene');
    expect(find.textContaining('bağlantı'), findsOneWidget);
    factors.failure = null;
    await tap(tester, retry);
    expect(field, findsNothing);
    factors.list = [_first];
    await tap(tester, retry);
    factors.failure = SecondFactorFailure.limited;
    await enter(tester);
    await tap(tester, submit);
    expect(find.textContaining('Çok fazla'), findsOneWidget);
    expect(field, findsOneWidget);
    expect(auth.exits, 0);
  });

  testWidgets(
    'retry after a failed write reloads devices, never repeats the write',
    (tester) async {
      await show(tester);
      factors.failure = SecondFactorFailure.busy;
      await tap(tester, add);
      expect(find.textContaining('Bir işlem sürüyor'), findsOneWidget);
      factors
        ..failure = null
        ..list = [_first];
      final retry = find.text('Tekrar dene');
      await tap(tester, retry);
      expect(factors.enrollments, 1);
      await tap(tester, find.text('Ana doğrulayıcı'));
      factors.failure = SecondFactorFailure.denied;
      await tap(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Kaldır'),
        ),
      );
      expect(find.textContaining('Tekrar giriş yap'), findsOneWidget);
      factors.failure = null;
      await tap(tester, retry);
      expect(factors.removed, ['first']);
      expect(spare, findsOneWidget);
    },
  );

  testWidgets(
    'dark large text, keyboard and reduced motion keep setup usable',
    (tester) async {
      await show(tester, small: true);
      await tap(tester, add);
      await tap(tester, showKey);
      await enter(tester);
      await tap(tester, submit);
      expect(spare, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
