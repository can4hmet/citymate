import 'dart:async';

import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/data/fake_auth_repository.dart';
import 'package:citymate/features/settings/data/device_sessions_repository.dart';
import 'package:citymate/features/settings/presentation/screens/account_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final _current = DeviceSession(
  isCurrent: true,
  startedAt: DateTime(2026, 8, 19, 9, 5).toUtc(),
  refreshedAt: DateTime(2026, 8, 20, 17, 12).toUtc(),
  platform: 'android',
);
final _other = DeviceSession(isCurrent: false, startedAt: DateTime(2026, 6, 6));
final _alone = DevicePage(sessions: [_current]);

class _Devices implements DeviceSessionsRepository {
  DevicePage page = DevicePage(sessions: [_current, _other]);
  final offsets = <int>[];
  final keys = <Object>[];
  int writes = 0;
  Completer<DevicePage>? loading;
  Completer<DevicePage>? writing;
  DeviceSessionFailure? failure;

  @override
  Future<DevicePage> read(Object sessionKey, {int offset = 0}) async {
    offsets.add(offset);
    keys.add(sessionKey);
    if (failure case final error?) throw error;
    return loading?.future ?? page;
  }

  @override
  Future<DevicePage> signOutOthers(Object sessionKey) async {
    writes++;
    keys.add(sessionKey);
    if (failure case final error?) throw error;
    return writing?.future ?? _alone;
  }
}

void main() {
  late FakeAuthRepository auth;
  late _Devices devices;
  final row = find.text('Oturum açık cihazlar');
  final logout = find.text('Diğer oturumlardan çıkış yap');
  final confirm = find.descendant(
    of: find.byType(AlertDialog),
    matching: find.text('Çıkış yap'),
  );
  final refresh = find.byTooltip('Oturumları yenile');
  final success = find.text('Diğer oturumlardan çıkış yapıldı.');
  final empty = find.text('Başka açık oturum yok.');
  void resume(WidgetTester tester) {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  }

  setUp(() {
    devices = _Devices();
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
          deviceSessionsRepositoryProvider.overrideWithValue(devices),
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
    expect(devices.offsets, isEmpty);
    if (!guest) await tap(tester, row);
  }

  testWidgets('pages append, refresh replaces the list and resume syncs', (
    tester,
  ) async {
    devices.page = DevicePage(sessions: [_current, _other], hasMore: true);
    await show(tester);
    expect(find.text('BU OTURUM'), findsOneWidget);
    expect(find.text('DİĞER OTURUMLAR'), findsOneWidget);
    expect(find.text('Android'), findsOneWidget);
    expect(find.text('Diğer oturum'), findsOneWidget);
    expect(find.textContaining('Giriş 19.08.2026 09:05'), findsOneWidget);
    expect(find.textContaining('Yenileme 20.08.2026 17:12'), findsOneWidget);
    expect(find.textContaining('Yenileme'), findsOneWidget);
    devices.page = DevicePage(
      sessions: [
        DeviceSession(
          isCurrent: false,
          startedAt: DateTime(2026),
          platform: 'ios',
        ),
      ],
    );
    final more = find.text('Daha fazla göster');
    await tap(tester, more);
    expect(devices.offsets, [0, 2]);
    expect(more, findsNothing);
    expect(find.text('iOS'), findsOneWidget);
    expect(find.text('Diğer oturum'), findsOneWidget);
    devices.page = _alone;
    await tap(tester, refresh);
    expect(empty, findsOneWidget);
    expect(logout, findsNothing);
    expect(find.text('iOS'), findsNothing);
    devices.page = DevicePage(sessions: [_current, _other]);
    resume(tester);
    await tester.pumpAndSettle();
    expect(devices.offsets, [0, 2, 0, 0]);
    expect(logout, findsOneWidget);
    expect(devices.keys, everyElement(same(auth.currentState.sessionKey)));
  });

  testWidgets('a failed refresh hides stale actions and retry only reads', (
    tester,
  ) async {
    final loading = devices.loading = Completer<DevicePage>();
    await show(tester);
    expect(find.text('Oturumlar yükleniyor…'), findsOneWidget);
    expect(logout, findsNothing);
    loading.complete(devices.page);
    await tester.pumpAndSettle();
    devices.failure = DeviceSessionFailure.network;
    await tap(tester, refresh);
    expect(find.textContaining('bağlantı'), findsOneWidget);
    expect(logout, findsNothing);
    devices.failure = null;
    await tap(tester, find.text('Tekrar dene'));
    expect(logout, findsOneWidget);
    expect(devices.offsets, [0, 0, 0]);
    expect(devices.writes, 0);
  });

  testWidgets('accessible controls, cancellation and one verified write', (
    tester,
  ) async {
    await show(tester);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await tap(tester, logout);
    expect(find.textContaining('Bu oturum açık kalacak'), findsOneWidget);
    expect(find.textContaining('erişim anahtarının süresi'), findsOneWidget);
    await tap(tester, find.text('Vazgeç'));
    expect(devices.writes, 0);
    await tap(tester, logout);
    final writing = devices.writing = Completer<DevicePage>();
    final point = tester.getCenter(confirm);
    await tester.tap(confirm);
    await tester.tapAt(point);
    await tester.pumpAndSettle();
    expect(success, findsNothing);
    expect(logout, findsNothing);
    resume(tester);
    await tester.pumpAndSettle();
    expect(devices.offsets, [0]);
    expect(devices.writes, 1);
    writing.complete(_alone);
    await tester.pumpAndSettle();
    expect(success, findsOneWidget);
    expect(logout, findsNothing);
    expect(find.text('Android'), findsOneWidget);
    expect(devices.keys, everyElement(same(auth.currentState.sessionKey)));
  });

  testWidgets('small dark screen with large text and unconfirmed sign-out', (
    tester,
  ) async {
    await show(tester, small: true);
    await tap(tester, logout);
    devices.failure = DeviceSessionFailure.unconfirmed;
    await tap(tester, confirm);
    expect(success, findsNothing);
    expect(find.textContaining('doğrulanamadı'), findsOneWidget);
    devices.failure = null;
    await tap(tester, find.text('Tekrar dene'));
    expect(devices.writes, 1);
    expect(devices.offsets, [0, 0]);
    expect(logout, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('back during a read discards the late result and stops sync', (
    tester,
  ) async {
    final loading = devices.loading = Completer<DevicePage>();
    await show(tester);
    await tap(tester, find.byTooltip('Geri'));
    loading.complete(devices.page);
    await tester.pumpAndSettle();
    resume(tester);
    await tester.pumpAndSettle();
    expect(devices.offsets, [0]);
    expect(row, findsOneWidget);
    expect(logout, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a different login removes the confirmation and its page', (
    tester,
  ) async {
    await show(tester);
    await tap(tester, logout);
    await login('two');
    await tester.pumpAndSettle();
    expect(confirm, findsNothing);
    expect(logout, findsNothing);
    expect(refresh, findsNothing);
    expect(devices.writes, 0);
    expect(find.text('Deniz'), findsOneWidget);
  });

  testWidgets('late write cannot follow logout and same-id login', (
    tester,
  ) async {
    await show(tester);
    await tap(tester, logout);
    final writing = devices.writing = Completer<DevicePage>();
    await tap(tester, confirm);
    await auth.signOut();
    await tester.pumpAndSettle();
    await login();
    await tester.pumpAndSettle();
    writing.complete(_alone);
    await tester.pumpAndSettle();
    resume(tester);
    await tester.pumpAndSettle();
    expect(devices.offsets, [0]);
    expect(devices.writes, 1);
    expect(success, findsNothing);
    expect(refresh, findsNothing);
    expect(row, findsOneWidget);
  });

  testWidgets(
    'device list is hidden during registration, recovery or guest mode',
    (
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
      expect(devices.offsets, isEmpty);
    },
  );
}
