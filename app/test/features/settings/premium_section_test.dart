import 'dart:async';

import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/onboarding/presentation/widgets/premium_map.dart';
import 'package:citymate/features/premium/data/premium_repository.dart';
import 'package:citymate/features/premium/data/purchase_restore.dart';
import 'package:citymate/features/premium/domain/premium_access.dart';
import 'package:citymate/features/settings/data/notification_repository.dart';
import 'package:citymate/features/settings/data/quiet_hours.dart';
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
  AuthState build() => _login(Object());

  AuthState _login(Object key) => AuthState.authenticated(
    _user,
    registration: RegistrationStatus.accepted,
    sessionKey: key,
  );

  void login() => state = _login(Object());

  void emit(AuthState next) {
    if (!identical(next, state)) state = next;
  }
}

final _start = DateTime.utc(2026, 12, 27, 14, 25);
final _end = DateTime.utc(2027, 1, 21, 17, 43);
final _revoked = DateTime.utc(2027, 1, 4, 9, 15);

PremiumAccess _access(PremiumStatus status) {
  final free = status == PremiumStatus.free;
  return PremiumAccess.fromJson({
    'status': status.name,
    'checked_at': switch (status) {
      PremiumStatus.scheduled => '2026-12-10T08:00:00Z',
      PremiumStatus.expired => '2027-02-01T08:00:00Z',
      _ => '2027-01-06T09:00:00Z',
    },
    'starts_at': free ? null : _start.toIso8601String(),
    'expires_at': free ? null : _end.toIso8601String(),
    'revoked_at': status == PremiumStatus.revoked
        ? _revoked.toIso8601String()
        : null,
  });
}

String _local(DateTime when) {
  final local = when.toLocal();
  String pad(int n) => n.toString().padLeft(2, '0');
  return '${pad(local.day)}.${pad(local.month)}.${local.year} ${pad(local.hour)}:${pad(local.minute)}';
}

class _Premium implements PremiumRepository {
  int reads = 0;
  PremiumStatus status = PremiumStatus.active;
  Completer<PremiumAccess>? pending;

  @override
  Future<PremiumAccess> load(AuthState session) async {
    reads++;
    return pending?.future ?? _access(status);
  }
}

class _Channels implements NotificationRepository {
  final writes = <(Object, NoticeTopic, NoticeChannel, bool)>[];
  bool premium = true;

  @override
  Future<NoticeSettings> load(AuthState session) async =>
      NoticeSettings.fromJson({
        'premium': premium,
        'can_email': false,
        'can_sms': false,
        'topics': {
          for (final topic in NoticeTopic.values)
            topic.name: {
              for (final channel in NoticeChannel.values)
                channel.name: writes.any(
                  (w) => w.$2 == topic && w.$3 == channel,
                ),
            },
        },
      });

  @override
  Future<NoticeSettings> set(
    AuthState session,
    NoticeTopic topic,
    NoticeChannel channel, {
    required bool enabled,
  }) {
    writes.add((session.sessionKey, topic, channel, enabled));
    return load(session);
  }

  @override
  Future<NoticeSettings> saveQuietHours(AuthState session, QuietHours value) =>
      throw UnimplementedError();
}

void main() {
  late _Auth auth;
  late _Premium premium;
  late _Channels channels;
  final price = find.text('Fiyat ve menü takibi');
  final title = find.text('CityMate Premium');
  final active = find.text('Üyeliğin aktif');
  final loading = find.text('Üyelik kontrol ediliyor…');
  final free = find.text('Ücretsiz plan');

  setUp(() {
    auth = _Auth();
    premium = _Premium();
    channels = _Channels();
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
          premiumRepositoryProvider.overrideWithValue(premium),
          restoreOfferProvider.overrideWith((_) async => null),
          notificationRepositoryProvider.overrideWithValue(channels),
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

  for (final (status, label) in [
    (PremiumStatus.free, 'Ücretsiz plan'),
    (PremiumStatus.scheduled, 'Başlangıç planlandı'),
    (PremiumStatus.active, 'Üyeliğin aktif'),
    (PremiumStatus.expired, 'Üyelik süresi doldu'),
    (PremiumStatus.revoked, 'Erişim geri alındı'),
  ]) {
    testWidgets('shows local dates and relevant actions for ${status.name}', (
      tester,
    ) async {
      premium.status = status;
      await show(tester);
      expect(title, findsOneWidget);
      expect(find.text(label), findsOneWidget);
      expect(find.byType(PremiumMap), findsOneWidget);
      expect(find.textContaining('₺'), findsNothing);
      expect(find.textContaining('yenilen'), findsNothing);
      expect(find.textContaining('satın alma'), findsOneWidget);
      final period =
          status == PremiumStatus.scheduled || status == PremiumStatus.active;
      expect(find.text(_local(_start)), period ? findsOneWidget : findsNothing);
      expect(
        find.text(_local(_end)),
        period || status == PremiumStatus.expired
            ? findsOneWidget
            : findsNothing,
      );
      expect(
        find.text(_local(_revoked)),
        status == PremiumStatus.revoked ? findsOneWidget : findsNothing,
      );
      expect(
        price,
        status == PremiumStatus.active ? findsOneWidget : findsNothing,
      );
    });
  }

  testWidgets('refresh hides old dates, handles failure and retries', (
    tester,
  ) async {
    await show(tester);
    expect(active, findsOneWidget);
    premium.pending = Completer<PremiumAccess>();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(loading, findsOneWidget);
    expect(price, findsNothing);
    expect(find.text(_local(_end)), findsNothing);
    premium.pending!.completeError(StateError('offline'));
    await tester.pumpAndSettle();
    expect(active, findsNothing);
    expect(free, findsNothing);
    premium
      ..pending = null
      ..status = PremiumStatus.free;
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(free, findsOneWidget);
  });

  testWidgets(
    'same account signing in again cannot reuse stale Premium action',
    (
      tester,
    ) async {
      await show(tester);
      final stale = tester
          .widget<SettingsRow>(
            find.widgetWithText(SettingsRow, 'Fiyat ve menü takibi'),
          )
          .onTap!;
      premium.pending = Completer<PremiumAccess>();
      auth.login();
      stale();
      await tester.pumpAndSettle();
      expect(loading, findsOneWidget);
      expect(find.byType(Switch), findsNothing);
      expect(active, findsNothing);
      expect(price, findsNothing);
      auth.emit(const AuthState.guest());
      await tester.pumpAndSettle();
      premium.pending!.complete(_access(PremiumStatus.active));
      await tester.pumpAndSettle();
      expect(find.text('Giriş yapın'), findsOneWidget);
      expect(active, findsNothing);
      expect(free, findsNothing);
    },
  );

  testWidgets(
    'incomplete registration, MFA and recovery never read membership',
    (
      tester,
    ) async {
      premium.pending = Completer<PremiumAccess>();
      await show(tester);
      final reads = premium.reads;
      for (final state in const [
        AuthState.authenticated(_user),
        AuthState.authenticated(
          _user,
          registration: RegistrationStatus.accepted,
          requiresPasswordReset: true,
        ),
        AuthState.authenticated(
          _user,
          registration: RegistrationStatus.accepted,
          requiresSecondFactor: true,
        ),
      ]) {
        auth.emit(state);
        await tester.pumpAndSettle();
        expect(find.text('Hesap doğrulaması gerekli'), findsOneWidget);
        expect(price, findsNothing);
        expect(premium.reads, reads);
      }
      premium.pending!.complete(_access(PremiumStatus.active));
      await tester.pumpAndSettle();
      expect(active, findsNothing);
    },
  );

  testWidgets('large dark type preserves price preferences and session guard', (
    tester,
  ) async {
    await show(tester, small: true);
    expect(title, findsOneWidget);
    expect(find.byType(PremiumMap), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(price);
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await tester.tap(price);
    await tester.pumpAndSettle();
    expect(find.byType(Switch), findsNWidgets(3));
    await tester.tap(find.text('Anlık bildirim'));
    await tester.pumpAndSettle();
    final write = channels.writes.single;
    expect(write.$2, NoticeTopic.price);
    expect(write.$3, NoticeChannel.push);
    expect(write.$4, isTrue);
    auth.login();
    await tester.pumpAndSettle();
    expect(find.byType(Switch), findsNothing);
    expect(find.textContaining('Oturum değişti'), findsOneWidget);
  });

  testWidgets('price channels refresh on expiry and foreground return', (
    tester,
  ) async {
    await show(tester);
    await tester.tap(price);
    await tester.pumpAndSettle();
    Switch push() => tester.widget<Switch>(find.byType(Switch).first);
    expect(push().onChanged, isNotNull);

    channels.premium = false;
    premium.status = PremiumStatus.expired;
    await tester.pump(const Duration(days: 16));
    await tester.pumpAndSettle();
    expect(push().onChanged, isNull);
    expect(find.textContaining('Premium üyelik gerekir'), findsOneWidget);

    channels.premium = true;
    premium.status = PremiumStatus.active;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(push().onChanged, isNotNull);
    expect(channels.writes, isEmpty);
  });

  testWidgets('the channel server can still deny a stale entitlement', (
    tester,
  ) async {
    channels.premium = false;
    await show(tester);
    await tester.tap(price);
    await tester.pumpAndSettle();
    expect(find.textContaining('Premium üyelik gerekir'), findsOneWidget);
    for (final toggle in tester.widgetList<Switch>(find.byType(Switch))) {
      expect(toggle.onChanged, isNull);
    }
    expect(channels.writes, isEmpty);
  });
}
