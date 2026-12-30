import 'dart:async';

import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/data/fake_auth_repository.dart';
import 'package:citymate/features/auth/presentation/widgets/brand_marks.dart';
import 'package:citymate/features/settings/data/linked_accounts_repository.dart';
import 'package:citymate/features/settings/presentation/screens/account_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _google = AccountMethod(provider: SocialProvider.google);
const _disabled = AccountMethod(
  provider: SocialProvider.apple,
  available: false,
);
const _linked = AccountMethod(
  provider: SocialProvider.google,
  identityId: 'g1',
  email: 'privatename@example.com',
  canUnlink: true,
);
const _protected = AccountMethod(
  provider: SocialProvider.google,
  identityId: 'g2',
  email: 'another@example.com',
);

class _Links implements LinkedAccountsRepository {
  List<AccountMethod> methods = [_google, _disabled];
  int reads = 0;
  final links = <SocialProvider>[];
  final removals = <String?>[];
  AccountLinkFailure? error;
  Completer<void>? launching;
  bool remove = true;

  void _guard(String userId) {
    expect(userId, 'fake-1');
    if (error case final failure?) throw failure;
  }

  @override
  Future<List<AccountMethod>> read(String userId) async {
    reads++;
    _guard(userId);
    return methods;
  }

  @override
  Future<void> link(String userId, SocialProvider provider) async {
    links.add(provider);
    _guard(userId);
    await launching?.future;
  }

  @override
  Future<void> unlink(String userId, AccountMethod method) async {
    removals.add(method.identityId);
    _guard(userId);
    if (remove) methods = methods.where((m) => m != method).toList();
  }
}

void main() {
  late FakeAuthRepository auth;
  late _Links links;
  final row = find.text('Bağlı hesaplar');
  final attach = find.text('Bağla');
  final detach = find.text('Bağlantıyı kaldır');
  final refresh = find.text('Durumu yenile');
  final success = find.text('Google hesabın bağlandı.');

  void resume(WidgetTester tester) {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  }

  setUp(() {
    links = _Links();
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
          linkedAccountsRepositoryProvider.overrideWithValue(links),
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
    expect(links.reads, 0);
    if (!guest) await tap(tester, row);
  }

  testWidgets('browser launch needs a matching server confirmation on resume', (
    tester,
  ) async {
    await show(tester);
    expect(links.reads, 1);
    expect(find.text('Apple'), findsOneWidget);
    expect(attach, findsOneWidget);
    await tap(tester, find.text('Apple'));
    expect(links.links, isEmpty);
    await tap(tester, attach);
    expect(links.links, [SocialProvider.google]);
    expect(success, findsNothing);
    expect(detach, findsNothing);
    links.methods = [_linked, _disabled];
    resume(tester);
    await tester.pumpAndSettle();
    expect(links.reads, 2);
    expect(success, findsOneWidget);
    expect(find.textContaining('privatename'), findsNothing);
    expect(detach, findsOneWidget);
  });

  testWidgets(
    'manual refresh handles cancellation, retry and a different provider',
    (tester) async {
      await show(tester);
      await tap(tester, attach);
      links.methods = const [
        _google,
        AccountMethod(provider: SocialProvider.apple, identityId: 'a1'),
      ];
      await tap(tester, refresh);
      expect(success, findsNothing);
      expect(attach, findsOneWidget);
      await tap(tester, attach);
      links
        ..methods = [_linked, _disabled]
        ..error = AccountLinkFailure.network;
      await tap(tester, refresh);
      expect(success, findsNothing);
      expect(find.textContaining('bağlantı'), findsOneWidget);
      links.error = null;
      await tap(tester, find.text('Tekrar dene'));
      expect(success, findsOneWidget);
      expect(links.links.length, 2);
    },
  );

  testWidgets(
    'provider mark opens the same action and server protection wins',
    (
      tester,
    ) async {
      await show(tester);
      links.error = AccountLinkFailure.disabled;
      await tap(tester, find.byType(GoogleMark));
      expect(links.links, [SocialProvider.google]);
      expect(success, findsNothing);
      links
        ..methods = [_linked, _disabled]
        ..error = null;
      await tap(tester, find.text('Tekrar dene'));
      await tap(tester, detach);
      links.error = AccountLinkFailure.protected;
      await tap(tester, find.text('Kaldır'));
      expect(find.textContaining('başka bir giriş yöntemi'), findsOneWidget);
      expect(find.text('Google bağlantısı kaldırıldı.'), findsNothing);
    },
  );

  testWidgets(
    'disconnect confirms the exact identity and checks the refreshed list',
    (tester) async {
      links.methods = [_linked, _protected, _disabled];
      await show(tester, small: true);
      expect(detach, findsOneWidget);
      expect(find.textContaining('başka bir giriş yöntemi'), findsOneWidget);
      await tap(tester, detach);
      await tap(tester, find.text('Vazgeç'));
      expect(links.removals, isEmpty);
      links.remove = false;
      await tap(tester, detach);
      await tap(tester, find.text('Kaldır'));
      expect(links.removals, ['g1']);
      expect(find.text('Google bağlantısı kaldırıldı.'), findsNothing);
      links.remove = true;
      await tap(tester, detach);
      await tap(tester, find.text('Kaldır'));
      expect(links.reads, 3);
      expect(links.removals, ['g1', 'g1']);
      expect(find.text('Google bağlantısı kaldırıldı.'), findsOneWidget);
      expect(detach, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('browser opening is single-flight even if resume arrives first', (
    tester,
  ) async {
    await show(tester);
    final opening = links.launching = Completer<void>();
    await tester.tap(attach);
    await tester.tap(attach);
    await tester.pump();
    expect(links.links, [SocialProvider.google]);
    links.methods = [_linked, _disabled];
    resume(tester);
    opening.complete();
    await tester.pumpAndSettle();
    expect(success, findsOneWidget);
    expect(links.reads, 2);
  });

  testWidgets('late browser result cannot follow a same-id login', (
    tester,
  ) async {
    await show(tester);
    final opening = links.launching = Completer<void>();
    await tester.tap(attach);
    await tester.pump();
    await auth.signOut();
    await tester.pumpAndSettle();
    await login();
    await tester.pumpAndSettle();
    opening.complete();
    await tester.pumpAndSettle();
    resume(tester);
    await tester.pumpAndSettle();
    expect(links.reads, 1);
    expect(success, findsNothing);
    expect(attach, findsNothing);
  });

  testWidgets('account changes dismiss the unlink confirmation', (
    tester,
  ) async {
    links.methods = [_linked];
    await show(tester);
    await tap(tester, detach);
    await login('two');
    await tester.pumpAndSettle();
    expect(find.text('Kaldır'), findsNothing);
    expect(detach, findsNothing);
    expect(links.removals, isEmpty);
  });

  testWidgets('linking is hidden during registration, recovery or guest mode', (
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
    expect(links.reads, 0);
  });
}
