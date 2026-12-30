import 'dart:async';

import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/premium/application/premium_access_provider.dart';
import 'package:citymate/features/premium/data/purchase_restore.dart';
import 'package:citymate/features/premium/domain/premium_access.dart';
import 'package:citymate/features/settings/application/notification_controller.dart';
import 'package:citymate/features/settings/data/notification_repository.dart';
import 'package:citymate/features/settings/presentation/screens/preference_pages.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _user = AppUser(
  id: 'same-id',
  displayName: 'Ada',
  accountType: AccountType.user,
  isEmailConfirmed: true,
);

class _Auth extends AuthController {
  @override
  AuthState build() => _member(Object());

  AuthState _member(Object key) => AuthState.authenticated(
    _user,
    sessionKey: key,
    registration: RegistrationStatus.accepted,
  );

  void login() => state = _member(Object());

  void requireVerification() => state = const AuthState.authenticated(_user);
}

class _Store implements PurchaseRestore {
  int checks = 0;
  int restores = 0;
  bool offline = false;
  RestoreResult outcome = RestoreResult.cancelled;
  Completer<RestoreOffer?>? loading;
  Completer<RestoreResult>? pending;

  @override
  Future<RestoreOffer?> offer(AuthState session) async {
    checks++;
    if (offline) throw StateError('offline');
    return loading?.future ??
        RestoreOffer(session.sessionKey, 'apple', const ['monthly']);
  }

  @override
  Future<RestoreResult> restore(AuthState session, RestoreOffer offer) async {
    restores++;
    expect(session.sessionKey, same(offer.sessionKey));
    return pending?.future ?? outcome;
  }
}

PremiumAccess _membership({required bool active}) => PremiumAccess.fromJson({
  'status': active ? 'active' : 'free',
  'checked_at': '2026-12-16T00:00:00Z',
  'starts_at': active ? '2026-12-01T00:00:00Z' : null,
  'expires_at': active ? '2027-01-01T00:00:00Z' : null,
  'revoked_at': null,
});

class _Channels extends NotificationController {
  int loads = 0;

  @override
  Future<NoticeSettings> build() async {
    loads++;
    return NoticeSettings.fromJson({
      'premium': false,
      'can_email': false,
      'can_sms': false,
      'topics': {
        for (final topic in NoticeTopic.values)
          topic.name: {for (final c in NoticeChannel.values) c.name: false},
      },
    });
  }
}

void main() {
  final row = find.widgetWithText(SettingsRow, 'Satın alımları geri yükle');
  final disabled = find.text('Bu mağazada geri yükleme henüz kullanılamıyor.');
  final initial = find.text(
    'Satın aldığın mağaza hesabını kullan. Tekrar ücret alınmaz.',
  );
  final success = find.text('Premium erişimin geri yüklendi.');
  late _Auth auth;
  late _Store store;
  late _Channels channels;
  late int reads;
  late bool active;
  Completer<PremiumAccess>? confirmation;

  setUp(() {
    auth = _Auth();
    store = _Store();
    channels = _Channels();
    reads = 0;
    active = false;
    confirmation = null;
  });

  Future<void> show(WidgetTester tester, {bool small = false}) async {
    await tester.binding.setSurfaceSize(
      small ? const Size(320, 640) : const Size(390, 844),
    );
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(() => auth),
          purchaseRestoreProvider.overrideWithValue(store),
          premiumAccessProvider.overrideWith((ref) async {
            ref.watch(authControllerProvider);
            reads++;
            return confirmation?.future ?? _membership(active: active);
          }),
          notificationControllerProvider.overrideWith(() => channels),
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
          home: const PreferencePage(section: Preference.subscription),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester) async {
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
  }

  testWidgets('a missing offer has no action while loading or after lookup', (
    tester,
  ) async {
    store.loading = Completer<RestoreOffer?>();
    await show(tester);
    expect(find.text('YAKINDA'), findsNothing);
    expect(tester.widget<SettingsRow>(row).onTap, isNull);
    store.loading!.complete(null);
    await tester.pumpAndSettle();
    expect(disabled, findsOneWidget);
    expect(tester.widget<SettingsRow>(row).onTap, isNull);
    expect(store.restores, 0);
  });

  testWidgets('an offer retry never starts restore, including at large scale', (
    tester,
  ) async {
    store.offline = true;
    await show(tester, small: true);
    expect(find.textContaining('Tekrar denemek'), findsOneWidget);
    store.offline = false;
    await tap(tester);
    expect(store.checks, 2);
    expect(store.restores, 0);
    expect(initial, findsOneWidget);
    await tap(tester);
    expect(store.restores, 1);
    expect(find.textContaining('iptal edildi'), findsOneWidget);
    expect(reads, 1);
    expect(tester.takeException(), isNull);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  });

  testWidgets(
    'restored refreshes both providers then waits for fresh Premium',
    (
      tester,
    ) async {
      active = true;
      await show(tester);
      final container = ProviderScope.containerOf(
        tester.element(row),
        listen: false,
      );
      final watch = container.listen(notificationControllerProvider, (_, _) {});
      await tester.pumpAndSettle();
      expect(channels.loads, 1);
      expect(initial, findsOneWidget);
      expect(store.restores, 0);
      store.pending = Completer<RestoreResult>();
      await tester.tap(row);
      await tester.tap(row);
      await tester.pump();
      expect(store.restores, 1);
      expect(tester.widget<SettingsRow>(row).onTap, isNull);
      confirmation = Completer<PremiumAccess>();
      store.pending!.complete(RestoreResult.restored);
      await tester.pumpAndSettle();
      expect(channels.loads, 2);
      expect(reads, 2);
      expect(success, findsNothing);
      expect(tester.widget<SettingsRow>(row).onTap, isNull);
      confirmation!.complete(_membership(active: true));
      await tester.pumpAndSettle();
      expect(success, findsOneWidget);
      expect(find.text('Fiyat ve menü takibi'), findsOneWidget);
      watch.close();
    },
  );

  testWidgets('an inactive entitlement cannot confirm restoration', (
    tester,
  ) async {
    store.outcome = RestoreResult.restored;
    await show(tester);
    await tap(tester);
    expect(reads, 2);
    expect(success, findsNothing);
    expect(find.textContaining('doğrulayamadık'), findsOneWidget);
    active = true;
    await tap(tester);
    expect(success, findsOneWidget);
  });

  testWidgets('same-id relogin rejects a stale action and late store result', (
    tester,
  ) async {
    store.pending = Completer<RestoreResult>();
    await show(tester);
    final old = tester.widget<SettingsRow>(row).onTap!;
    await tester.tap(row);
    await tester.pump();
    auth.login();
    await tester.pumpAndSettle();
    old();
    final before = reads;
    store.pending!.complete(RestoreResult.restored);
    await tester.pumpAndSettle();
    expect(reads, before);
    expect(initial, findsOneWidget);
    expect(store.restores, 1);
    expect(success, findsNothing);
    auth.requireVerification();
    await tester.pumpAndSettle();
    expect(row, findsNothing);
    expect(store.checks, 2);
  });

  for (final (result, status, description) in [
    (RestoreResult.expired, 'Üyelik süresi doldu', 'süresi dol'),
    (RestoreResult.revoked, 'Erişim geri alındı', 'geri alın'),
    (RestoreResult.unavailable, 'Ücretsiz plan', 'Tekrar denemek'),
  ]) {
    testWidgets('refresh stale Premium and channels after ${result.name}', (
      tester,
    ) async {
      active = true;
      store.outcome = result;
      await show(tester);
      expect(find.text('Fiyat ve menü takibi'), findsOneWidget);
      final container = ProviderScope.containerOf(
        tester.element(row),
        listen: false,
      );
      final subscription = container.listen(
        notificationControllerProvider,
        (_, _) {},
      );
      await tester.pumpAndSettle();
      confirmation = Completer<PremiumAccess>();
      await tap(tester);
      expect(channels.loads, 2);
      expect(reads, 2);
      expect(find.text('Fiyat ve menü takibi'), findsNothing);
      expect(find.text('Üyeliğin aktif'), findsNothing);
      confirmation!.complete(
        result == RestoreResult.unavailable
            ? _membership(active: false)
            : PremiumAccess.fromJson({
                'status': result.name,
                'checked_at': '2027-01-02T00:00:00Z',
                'starts_at': '2026-12-01T00:00:00Z',
                'expires_at': '2027-01-01T00:00:00Z',
                'revoked_at': result == RestoreResult.revoked
                    ? '2026-12-31T00:00:00Z'
                    : null,
              }),
      );
      await tester.pumpAndSettle();
      expect(find.text(status), findsOneWidget);
      expect(
        find.descendant(of: row, matching: find.textContaining(description)),
        findsOneWidget,
      );
      expect(success, findsNothing);
      subscription.close();
    });
  }

  for (final (result, text) in [
    (RestoreResult.mismatch, 'eşleşmiyor'),
    (RestoreResult.denied, 'doğrulanamadı'),
    (RestoreResult.notFound, 'bulunamadı'),
    (RestoreResult.pending, 'onay bekliyor'),
    (RestoreResult.limited, 'Çok fazla'),
    (RestoreResult.busy, 'sürüyor'),
    (RestoreResult.unconfigured, 'henüz kullanılamıyor'),
    (RestoreResult.unsupported, 'henüz kullanılamıyor'),
  ]) {
    testWidgets('restoration result ${result.name} never claims success', (
      tester,
    ) async {
      store.outcome = result;
      await show(tester);
      await tap(tester);
      expect(find.textContaining(text), findsOneWidget);
      expect(success, findsNothing);
      if (result == RestoreResult.unconfigured ||
          result == RestoreResult.unsupported) {
        expect(tester.widget<SettingsRow>(row).onTap, isNull);
      }
    });
  }
}
