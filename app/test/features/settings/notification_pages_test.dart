import 'dart:async';

import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/design_system/components/controls/pulse_button.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/data/fake_auth_repository.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/settings/data/notification_device.dart';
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
  _Auth(this.initial);

  final AuthState initial;
  @override
  AuthState build() => initial;

  void login() {
    final key = Object();
    state = AuthState.authenticated(
      _user,
      sessionKey: key,
      registration: RegistrationStatus.accepted,
    );
  }
}

class _Device implements NotificationDevice {
  int sends = 0;
  final opened = <bool>[];
  bool opens = true;
  TestNotice result = TestNotice.accepted;
  Completer<TestNotice>? pending;

  @override
  Future<TestNotice> sendTest() async {
    sends++;
    return pending?.future ?? result;
  }

  @override
  Future<bool> openSettings({required bool channel}) async {
    opened.add(channel);
    return opens;
  }
}

class _Notices implements NotificationRepository {
  int loads = 0;
  bool reject = false;
  bool loseReply = false;
  bool premium = false;
  bool sms = false;
  bool email = true;
  QuietHours hours = const QuietHours();
  final writes = <(NoticeTopic, NoticeChannel, bool)>[];
  final selections = <(NoticeTopic, NoticeChannel), bool>{};
  Completer<NoticeSettings>? loading;
  Completer<NoticeSettings>? saving;

  NoticeSettings get settings => NoticeSettings.fromJson({
    'premium': premium,
    'quiet_hours': hours.toJson(),
    'can_email': email,
    'can_sms': sms,
    'topics': {
      for (final topic in NoticeTopic.values)
        topic.name: {
          for (final channel in NoticeChannel.values)
            channel.name:
                selections[(topic, channel)] ??
                (channel == NoticeChannel.push && topic != NoticeTopic.price),
        },
    },
  });

  @override
  Future<NoticeSettings> load(AuthState session) async {
    loads++;
    return loading?.future ?? settings;
  }

  @override
  Future<NoticeSettings> saveQuietHours(
    AuthState session,
    QuietHours value,
  ) async {
    hours = value;
    return settings;
  }

  @override
  Future<NoticeSettings> set(
    AuthState session,
    NoticeTopic topic,
    NoticeChannel channel, {
    required bool enabled,
  }) async {
    writes.add((topic, channel, enabled));
    if (reject) throw StateError('unavailable');
    if (saving case final delayed?) return delayed.future;
    selections[(topic, channel)] = enabled;
    if (loseReply) throw StateError('lost response');
    return settings;
  }
}

void main() {
  late _Auth auth;
  late _Device device;
  late _Notices notices;
  const member = AuthState.authenticated(
    _user,
    registration: RegistrationStatus.accepted,
  );
  final send = find.text('Test bildirimi gönder');
  final settings = find.text('Cihaz ayarlarını aç');
  final appointment = find.text('Randevu hatırlatmaları');
  final price = find.text('Fiyat ve menü takibi');
  final marketing = find.text('Kampanya ve duyurular');
  final switches = find.byType(SwitchListTile);
  final back = find.byTooltip('Geri');

  setUp(() {
    device = _Device();
    notices = _Notices();
  });

  Future<void> show(
    WidgetTester tester, {
    AuthState session = member,
    bool small = false,
  }) async {
    auth = _Auth(session);
    final repository = FakeAuthRepository();
    addTearDown(repository.dispose);
    if (small) {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
    }
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(repository),
          authControllerProvider.overrideWith(() => auth),
          notificationDeviceProvider.overrideWithValue(device),
          notificationRepositoryProvider.overrideWithValue(notices),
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
          home: const PreferencePage(section: Preference.notifications),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    if (target.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
    }
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  SwitchListTile tile(WidgetTester tester, int index) =>
      tester.widget<SwitchListTile>(switches.at(index));

  testWidgets('guest tests locally on request only, with one live result', (
    tester,
  ) async {
    await show(tester, session: const AuthState.guest());
    expect(find.text('Giriş yapın'), findsOneWidget);
    expect(find.text('Sessiz saatler'), findsOneWidget);
    expect(find.byType(Switch), findsNothing);
    expect(notices.loads, 0);
    expect(device.sends, 0);
    expect(find.byType(PulseButton), findsOneWidget);
    device.pending = Completer<TestNotice>();
    await tester.tap(send);
    await tester.tap(send);
    await tester.pump();
    expect(device.sends, 1);
    expect(
      tester.widget<PulseButton>(find.byType(PulseButton)).isLoading,
      isTrue,
    );
    device.pending!.complete(TestNotice.accepted);
    await tester.pumpAndSettle();
    expect(
      find.ancestor(
        of: find.textContaining('Cihazın testi kabul etti'),
        matching: find.byWidgetPredicate(
          (w) => w is Semantics && (w.properties.liveRegion ?? false),
        ),
      ),
      findsOneWidget,
    );
    expect(notices.writes, isEmpty);
  });

  testWidgets('blocked permission and channel point to their own settings', (
    tester,
  ) async {
    await show(tester);
    for (final blocked in [TestNotice.blocked, TestNotice.channelBlocked]) {
      device.result = blocked;
      await tap(tester, send);
      expect(find.byType(PulseButton), findsOneWidget);
      expect(send, findsNothing);
      await tap(tester, settings);
      expect(send, findsOneWidget);
      expect(device.opened.last, blocked == TestNotice.channelBlocked);
    }
    expect(device.sends, 2);
    device.opens = false;
    await tap(tester, send);
    await tap(tester, settings);
    expect(find.textContaining('açılamadı'), findsOneWidget);
    device.result = TestNotice.quiet;
    await tap(tester, send);
    expect(find.textContaining('sessiz'), findsOneWidget);
  });

  testWidgets('slow or unavailable account API never blocks a device test', (
    tester,
  ) async {
    notices.loading = Completer<NoticeSettings>();
    await show(tester);
    device.result = TestNotice.failed;
    await tap(tester, send);
    expect(find.textContaining('gönderilemedi'), findsOneWidget);
    notices.loading!.completeError(StateError('offline'));
    await tester.pumpAndSettle();
    expect(appointment, findsNothing);
    expect(marketing, findsOneWidget);
    device.result = TestNotice.accepted;
    await tap(tester, send);
    notices.loading = null;
    await tap(tester, find.text('Tekrar dene'));
    expect(appointment, findsOneWidget);
    expect(notices.loads, 2);
    expect(device.sends, 2);
  });

  testWidgets(
    'five topics use separate channel choices and marketing consent',
    (
      tester,
    ) async {
      await show(tester);
      expect(find.text('İşletme duyuruları'), findsOneWidget);
      expect(find.text('Yorum yanıtları'), findsOneWidget);
      expect(find.text('Nöbetçi eczane uyarıları'), findsOneWidget);
      expect(find.text('Anlık'), findsNWidgets(4));
      expect(price, findsOneWidget);
      expect(marketing, findsOneWidget);
      expect(find.byType(Switch), findsOneWidget);
      await tap(tester, appointment);
      expect(switches, findsNWidgets(3));
      expect(tile(tester, 0).value, isTrue);
      expect(tile(tester, 1).value, isFalse);
      expect(tile(tester, 2).onChanged, isNull);
      expect(find.textContaining('telefon numarası'), findsOneWidget);
      await tap(tester, find.text('E-posta'));
      expect(tile(tester, 1).value, isTrue);
      expect(notices.writes, [
        (NoticeTopic.appointment, NoticeChannel.email, true),
      ]);
      await tap(tester, back);
      expect(find.text('Anlık · E-posta'), findsOneWidget);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
      await tap(tester, price);
      expect(find.textContaining('Premium'), findsOneWidget);
      for (final row in tester.widgetList<SwitchListTile>(switches)) {
        expect(row.onChanged, isNull);
      }
    },
  );

  testWidgets('large dark text, Premium and missing e-mail stay accessible', (
    tester,
  ) async {
    notices
      ..email = false
      ..sms = true
      ..premium = true;
    await show(tester, small: true);
    expect(send.hitTestable(), findsOneWidget);
    await tap(tester, price);
    expect(tile(tester, 1).onChanged, isNull);
    expect(find.textContaining('e-posta adresi'), findsOneWidget);
    await tap(tester, find.text('SMS'));
    expect(notices.writes, [(NoticeTopic.price, NoticeChannel.sms, true)]);
    expect(tester.takeException(), isNull);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  });

  testWidgets('failed changes recover authoritative values before retry', (
    tester,
  ) async {
    await show(tester);
    await tap(tester, appointment);
    notices.reject = true;
    await tap(tester, find.text('Anlık bildirim'));
    expect(find.textContaining('doğrulayamadık'), findsOneWidget);
    expect(tile(tester, 0).value, isTrue);
    notices.reject = false;
    await tap(tester, find.text('Anlık bildirim'));
    expect(tile(tester, 0).value, isFalse);
    await tap(tester, back);
    expect(
      find.descendant(
        of: find.ancestor(of: appointment, matching: find.byType(SettingsRow)),
        matching: find.text('Kapalı'),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'a lost reply shows the saved setting without claiming a failed write',
    (tester) async {
      await show(tester);
      await tap(tester, appointment);
      notices.loseReply = true;
      await tap(tester, find.text('Anlık bildirim'));
      expect(tile(tester, 0).value, isFalse);
      expect(find.textContaining('kaydedilemedi'), findsNothing);
      expect(find.textContaining('doğrulayamadık'), findsOneWidget);
      expect(notices.writes, hasLength(1));
    },
  );

  testWidgets('late response and stale control cannot edit a new session', (
    tester,
  ) async {
    await show(tester);
    await tap(tester, appointment);
    notices.saving = Completer<NoticeSettings>();
    final stale = tile(tester, 0).onChanged!;
    await tester.tap(find.text('Anlık bildirim'));
    await tester.pump();
    expect(tile(tester, 1).onChanged, isNull);
    auth.login();
    stale(false);
    await tester.pumpAndSettle();
    expect(switches, findsNothing);
    expect(find.textContaining('Oturum değişti'), findsOneWidget);
    notices.saving!.complete(notices.settings);
    await tester.pumpAndSettle();
    expect(notices.writes, hasLength(1));
    expect(find.text('Tercihin kaydedildi.'), findsNothing);
    await tap(tester, back);
    expect(appointment, findsOneWidget);
  });

  testWidgets('restricted sessions cannot read or change preferences', (
    tester,
  ) async {
    await show(
      tester,
      session: const AuthState.authenticated(
        _user,
        requiresSecondFactor: true,
        registration: RegistrationStatus.accepted,
      ),
    );
    expect(find.byType(Switch), findsNothing);
    expect(notices.loads, 0);
    expect(marketing, findsNothing);
  });
}
