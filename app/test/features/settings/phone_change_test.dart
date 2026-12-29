import 'dart:async';

import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/data/fake_auth_repository.dart';
import 'package:citymate/features/settings/data/phone_change_repository.dart';
import 'package:citymate/features/settings/presentation/screens/account_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _original = '+905550000001';
const _target = '+905550000002';

class _Phones implements PhoneChangeRepository {
  String? current;
  int reads = 0;
  final starts = <String>[];
  final checks = <String>[];
  PhoneChangeFailure? failure;
  Completer<PhoneChallenge?>? checking;

  void _guard(String id) {
    expect(id, 'fake-1');
    if (failure case final problem?) throw problem;
  }

  @override
  Future<String?> read(String userId) async {
    reads++;
    _guard(userId);
    return current;
  }

  @override
  Future<PhoneChallenge> start(String userId, String phone) async {
    starts.add(phone);
    _guard(userId);
    return PhoneChallenge(id: 'start-$reads', current: current != null);
  }

  @override
  Future<PhoneChallenge?> verify(
    String userId,
    PhoneChallenge challenge,
    String code,
  ) async {
    checks.add(challenge.id);
    _guard(userId);
    if (checking != null) return checking!.future;
    if (code != (challenge.current ? '112233' : '445566')) {
      throw PhoneChangeFailure.invalid;
    }
    if (challenge.current) {
      return const PhoneChallenge(id: 'next', current: false);
    }
    current = starts.last;
    return null;
  }
}

void main() {
  late FakeAuthRepository auth;
  late _Phones phones;
  final row = find.text('Telefon');
  final field = find.byType(TextField);
  final send = find.text('Devam et');
  final check = find.text('Kontrol et');
  final first = find.text('Mevcut numaranı doğrula');
  final second = find.text('Yeni numaranı doğrula');
  final saved = find.text('Telefon numaran güncellendi.');

  setUp(() {
    phones = _Phones();
    auth = FakeAuthRepository(
      seed: const [
        SeedAccount(
          email: 'one@example.com',
          password: 'test',
          displayName: 'Ada',
        ),
        SeedAccount(
          email: 'two@example.com',
          password: 'test',
          displayName: 'Deniz',
        ),
        SeedAccount(
          email: 'pending@example.com',
          password: 'test',
          displayName: 'Ece',
          hasAcceptedDocuments: false,
        ),
      ],
    );
    addTearDown(auth.dispose);
  });

  Future<void> login([String name = 'one']) async {
    await auth.signInWithEmail(email: '$name@example.com', password: 'test');
  }

  Future<void> tap(WidgetTester tester, Finder button) async {
    await tester.pumpAndSettle();
    if (button.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(button);
    }
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  Future<void> show(
    WidgetTester tester, {
    bool small = false,
    bool guest = false,
  }) async {
    if (small) {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
    }
    if (guest) {
      await auth.resolveStoredSession();
    } else {
      await login();
    }
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          phoneChangeRepositoryProvider.overrideWithValue(phones),
        ],
        child: MaterialApp(
          theme: small ? AppTheme.dark() : AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(small ? 1.8 : 1),
              disableAnimations: small,
            ),
            child: child!,
          ),
          home: const AccountSettings(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(phones.reads, 0);
    if (!guest) await tap(tester, row);
  }

  String input(WidgetTester tester) =>
      tester.widget<TextField>(field).controller!.text;

  testWidgets(
    'phone add validates Turkish mobiles and needs one explicit check',
    (tester) async {
      await show(tester);
      expect(phones.reads, 1);
      expect(tester.widget<TextField>(field).keyboardType, TextInputType.phone);
      for (final invalid in [
        '+15550000002',
        '0555abc0000002',
        '+9005550000002',
        '02120000000',
      ]) {
        await tester.enterText(field, invalid);
        await tap(tester, send);
        expect(phones.starts, isEmpty);
      }
      await tester.enterText(field, '0 (555) 000-00-02');
      await tap(tester, send);
      expect(phones.starts, [_target]);
      expect(first, findsNothing);
      expect(second, findsOneWidget);
      expect(find.text('2 / 2'), findsNothing);
      expect(input(tester), isEmpty);
      await tester.enterText(field, '123');
      await tap(tester, check);
      await tester.enterText(field, '44 55 66');
      await tester.pumpAndSettle();
      expect(phones.checks, isEmpty);
      await tap(tester, check);
      expect(saved, findsOneWidget);
      expect(phones.current, _target);
      expect(phones.checks, ['start-1']);
    },
  );

  testWidgets(
    'phone change checks current then new with keyboard and large text',
    (tester) async {
      phones.current = _original;
      await show(tester, small: true);
      tester.view.viewInsets = FakeViewPadding(
        bottom: 250 * tester.view.devicePixelRatio,
      );
      addTearDown(tester.view.resetViewInsets);
      await tester.enterText(field, '5550000001');
      await tap(tester, send);
      expect(phones.starts, isEmpty);
      await tester.enterText(field, _target);
      await tap(tester, send);
      expect(first, findsOneWidget);
      expect(find.text('1 / 2'), findsOneWidget);
      await tester.enterText(field, '445566');
      await tap(tester, check);
      expect(find.textContaining('Kod hatalı'), findsOneWidget);
      expect(input(tester), isEmpty);
      expect(first, findsOneWidget);
      await tester.enterText(field, '112233');
      await tap(tester, check);
      expect(second, findsOneWidget);
      expect(find.text('2 / 2'), findsOneWidget);
      expect(input(tester), isEmpty);
      expect(phones.current, _original);
      await tester.enterText(field, '445566');
      await tester.pumpAndSettle();
      expect(phones.checks, ['start-1', 'start-1']);
      await tap(tester, check);
      expect(phones.checks, ['start-1', 'start-1', 'next']);
      expect(phones.current, _target);
      expect(saved, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'phone back restarts with a fresh request and errors remain actionable',
    (tester) async {
      phones.failure = PhoneChangeFailure.network;
      await show(tester);
      expect(find.textContaining('bağlantı'), findsOneWidget);
      phones.failure = null;
      await tap(tester, find.text('Tekrar dene'));
      await tester.enterText(field, _target);
      phones.failure = PhoneChangeFailure.limited;
      await tap(tester, send);
      expect(find.textContaining('bekle'), findsOneWidget);
      expect(input(tester), _target);
      phones.failure = null;
      await tap(tester, send);
      await tester.enterText(field, '123');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(input(tester), _target);
      await tap(tester, send);
      expect(input(tester), isEmpty);
      expect(phones.starts, [_target, _target, _target]);
      phones.failure = PhoneChangeFailure.expired;
      await tester.enterText(field, '445566');
      await tap(tester, check);
      expect(find.textContaining('süresi doldu'), findsOneWidget);
      expect(saved, findsNothing);
    },
  );

  testWidgets('phone initialization can recover from denied and unavailable', (
    tester,
  ) async {
    phones.failure = PhoneChangeFailure.denied;
    await show(tester);
    expect(find.textContaining('Tekrar giriş yap'), findsOneWidget);
    expect(field, findsNothing);
    phones.failure = PhoneChangeFailure.unavailable;
    await tap(tester, find.text('Tekrar dene'));
    expect(find.textContaining('kullanılamıyor'), findsOneWidget);
    expect(field, findsNothing);
    phones.failure = null;
    await tap(tester, find.text('Tekrar dene'));
    expect(input(tester), isEmpty);
    expect(phones.starts, isEmpty);
  });

  testWidgets('phone late confirmation cannot cross sessions or submit twice', (
    tester,
  ) async {
    await show(tester);
    await tester.enterText(field, _target);
    await tap(tester, send);
    final late = phones.checking = Completer<PhoneChallenge?>();
    await tester.enterText(field, '445566');
    await tester.pumpAndSettle();
    await tester.tap(check);
    await tester.tap(check);
    await tester.pump();
    expect(phones.checks, ['start-1']);
    expect(input(tester), isEmpty);
    await auth.signOut();
    await tester.pumpAndSettle();
    await login();
    await tester.pumpAndSettle();
    late.complete(null);
    await tester.pumpAndSettle();
    expect(saved, findsNothing);
    expect(field, findsNothing);
    expect(find.text(_target), findsNothing);
  });

  testWidgets('phone is hidden for guest, incomplete and recovery sessions', (
    tester,
  ) async {
    await show(tester, guest: true);
    expect(row, findsNothing);
    await login('pending');
    await tester.pumpAndSettle();
    expect(row, findsNothing);
    await auth.sendPasswordReset('one@example.com');
    await auth.verifyPasswordResetCode(
      email: 'one@example.com',
      code: FakeAuthRepository.validCode,
    );
    await tester.pumpAndSettle();
    expect(row, findsNothing);
    expect(phones.reads, 0);
  });
}
