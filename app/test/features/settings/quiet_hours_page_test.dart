import 'dart:async';

import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/design_system/components/controls/pulse_button.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/data/fake_auth_repository.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/settings/data/notification_repository.dart';
import 'package:citymate/features/settings/data/quiet_hours.dart';
import 'package:citymate/features/settings/presentation/screens/preference_pages.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Auth extends AuthController {
  @override
  AuthState build() => _session(Object());

  void login() => state = _session(Object());

  AuthState _session(Object key) => AuthState.authenticated(
    const AppUser(
      id: 'same-account',
      displayName: 'Ada',
      accountType: AccountType.user,
      isEmailConfirmed: true,
    ),
    sessionKey: key,
    registration: RegistrationStatus.accepted,
  );
}

class _Repository implements NotificationRepository {
  QuietHours? saved = const QuietHours();
  Completer<NoticeSettings>? loading;
  Completer<NoticeSettings>? saving;
  bool fail = false;
  bool lostConnection = false;
  final writes = <QuietHours>[];

  NoticeSettings get snapshot => NoticeSettings.fromJson({
    'premium': false,
    'can_email': false,
    'can_sms': false,
    'quiet_hours': saved?.toJson(),
    'topics': {
      for (final topic in NoticeTopic.values)
        topic.name: {
          for (final channel in NoticeChannel.values) channel.name: false,
        },
    },
  });

  @override
  Future<NoticeSettings> load(AuthState session) async {
    if (lostConnection) throw StateError('read failed');
    return loading?.future ?? snapshot;
  }

  @override
  Future<NoticeSettings> saveQuietHours(
    AuthState session,
    QuietHours value,
  ) async {
    writes.add(value);
    if (fail) throw StateError('offline');
    if (saving case final delayed?) return delayed.future;
    saved = value;
    if (lostConnection) throw StateError('lost write response');
    return snapshot;
  }

  @override
  Future<NoticeSettings> set(
    AuthState session,
    NoticeTopic topic,
    NoticeChannel channel, {
    required bool enabled,
  }) => throw UnimplementedError();
}

void main() {
  late _Auth auth;
  late _Repository repo;
  const on = QuietHours(enabled: true);
  final row = find.widgetWithText(SettingsRow, 'Sessiz saatler');
  final toggle = find.byType(Switch);
  final save = find.widgetWithText(PulseButton, 'Kaydet');
  final back = find.byTooltip('Geri');
  final picker = find.byType(TimePickerDialog);

  setUp(() {
    auth = _Auth();
    repo = _Repository();
  });

  Future<void> tap(WidgetTester tester, Finder target) async {
    if (target.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
    }
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> show(
    WidgetTester tester, {
    bool small = false,
    String? deviceZone = QuietHours.turkey,
  }) async {
    final repository = FakeAuthRepository();
    addTearDown(repository.dispose);
    if (small) {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
    }
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(() => auth),
          authRepositoryProvider.overrideWithValue(repository),
          notificationRepositoryProvider.overrideWithValue(repo),
          deviceTimeZoneProvider.overrideWith((_) async => deviceZone),
        ],
        child: MaterialApp(
          theme: small ? AppTheme.dark() : AppTheme.light(),
          locale: const Locale('tr', 'TR'),
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('tr', 'TR')],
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
    expect(find.text('YAKINDA'), findsNothing);
    await tap(tester, row);
  }

  Future<void> pick(WidgetTester tester, String field, TimeOfDay value) async {
    await tap(tester, find.text(field));
    expect(MediaQuery.alwaysUse24HourFormatOf(tester.element(picker)), isTrue);
    Navigator.of(tester.element(picker)).pop(value);
    await tester.pumpAndSettle();
  }

  testWidgets('editable overnight range, explicit save and account summary', (
    tester,
  ) async {
    await show(tester);
    expect(tester.widget<PulseButton>(save).onPressed, isNull);
    expect(find.text('22:00'), findsNothing);
    await tap(tester, toggle);
    expect(find.text('22:00'), findsOneWidget);
    expect(find.text('08:00'), findsOneWidget);
    expect(find.textContaining('ertesi gün'), findsOneWidget);
    expect(
      tester.getTopLeft(find.byIcon(AppIcons.themeLight)).dx,
      tester
          .getTopLeft(
            find.descendant(
              of: find.byType(SettingsGroup),
              matching: find.byIcon(AppIcons.moonStar),
            ),
          )
          .dx,
    );
    expect(
      tester.getTopRight(find.text('22:00')).dx,
      tester.getTopRight(find.text('08:00')).dx,
    );
    expect(find.text('Türkiye'), findsOneWidget);
    expect(repo.writes, isEmpty);
    await tap(tester, save);
    expect(repo.writes, [on]);
    expect(tester.widget<PulseButton>(save).onPressed, isNull);
    await tap(tester, back);
    expect(tester.widget<SettingsRow>(row).value, '22:00–08:00');
    await tap(tester, row);
    await tap(tester, toggle);
    await tap(tester, save);
    await tap(tester, back);
    expect(tester.widget<SettingsRow>(row).value, 'Kapalı');
  });

  testWidgets('picker cancellation and back never persist a draft', (
    tester,
  ) async {
    repo.saved = on;
    await show(tester);
    await tap(tester, find.text('Başlangıç'));
    expect(tester.widget<TimePickerDialog>(picker).initialTime.hour, 22);
    await tap(tester, find.text('Vazgeç'));
    expect(tester.widget<PulseButton>(save).onPressed, isNull);
    await pick(tester, 'Başlangıç', const TimeOfDay(hour: 6, minute: 5));
    expect(find.text('06:05'), findsOneWidget);
    expect(find.textContaining('ertesi gün'), findsNothing);
    await tap(tester, back);
    expect(repo.writes, isEmpty);
    await tap(tester, row);
    expect(find.text('22:00'), findsOneWidget);
  });

  testWidgets('equal hours block saving but never block disabling', (
    tester,
  ) async {
    repo.saved = on;
    await show(tester);
    await pick(tester, 'Bitiş', const TimeOfDay(hour: 22, minute: 0));
    expect(find.textContaining('aynı olamaz'), findsOneWidget);
    expect(tester.widget<PulseButton>(save).onPressed, isNull);
    await tap(tester, toggle);
    expect(find.textContaining('aynı olamaz'), findsNothing);
    await tap(tester, save);
    expect(repo.writes, [const QuietHours()]);
  });

  testWidgets(
    'three zone choices, no silent switch, dark large text and retry',
    (
      tester,
    ) async {
      repo.saved = on.copyWith(timeZone: 'Europe/Paris');
      await show(
        tester,
        small: true,
        deviceZone: 'America/Argentina/Buenos_Aires',
      );
      expect(tester.widget<PulseButton>(save).onPressed, isNull);
      expect(find.text('Türkiye'), findsOneWidget);
      expect(find.text('Paris'), findsOneWidget);
      await pick(tester, 'Bitiş', const TimeOfDay(hour: 9, minute: 45));
      await tap(tester, find.text('Buenos Aires'));
      repo.fail = true;
      await tap(tester, save);
      expect(find.text('Kaydı doğrulayamadık. Tekrar dene.'), findsOneWidget);
      expect(find.text('09:45'), findsOneWidget);
      repo.fail = false;
      await tap(tester, save);
      final expected = on.copyWith(
        timeZone: 'America/Argentina/Buenos_Aires',
        endMinute: 585,
      );
      expect(repo.writes, [expected, expected]);
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    },
  );

  testWidgets('uncertain saves allow restoring the previous schedule', (
    tester,
  ) async {
    await show(tester);
    await tap(tester, toggle);
    repo.lostConnection = true;
    await tap(tester, save);
    expect(repo.saved, on);
    expect(tester.widget<Switch>(toggle).value, isTrue);
    await tap(tester, toggle);
    expect(find.textContaining('doğrulayamadık'), findsOneWidget);
    expect(tester.widget<PulseButton>(save).onPressed, isNotNull);
    await tap(tester, back);
    expect(tester.widget<SettingsRow>(row).value, 'Doğrulanamadı');
    await tap(tester, row);
    expect(find.textContaining('doğrulayamadık'), findsOneWidget);
    repo.lostConnection = false;
    await tap(tester, save);
    expect(repo.writes, [on, const QuietHours()]);
    expect(find.text('Sessiz saatler kaydedildi.'), findsOneWidget);
    expect(tester.widget<PulseButton>(save).onPressed, isNull);
    await tap(tester, back);
    expect(tester.widget<SettingsRow>(row).value, 'Kapalı');
  });

  testWidgets('loading, retry and an older server never invent a schedule', (
    tester,
  ) async {
    repo.loading = Completer<NoticeSettings>();
    await show(tester);
    expect(toggle, findsNothing);
    repo.loading!.completeError(StateError('offline'));
    await tester.pumpAndSettle();
    repo
      ..loading = null
      ..saved = null;
    await tap(tester, find.text('Tekrar dene'));
    expect(find.textContaining('henüz kullanılamıyor'), findsOneWidget);
    expect(save, findsNothing);
    repo.saved = on;
    await tap(tester, find.text('Tekrar dene'));
    expect(find.text('22:00'), findsOneWidget);
  });

  testWidgets('one request only, a new sign-in discards delayed success', (
    tester,
  ) async {
    repo.saving = Completer<NoticeSettings>();
    await show(tester);
    await tap(tester, toggle);
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.tap(save);
    await tester.pump();
    expect(repo.writes, [on]);
    expect(tester.widget<Switch>(toggle).onChanged, isNull);
    auth.login();
    await tester.pumpAndSettle();
    expect(toggle, findsNothing);
    expect(find.textContaining('Oturum değişti'), findsOneWidget);
    repo.saving!.complete(repo.snapshot);
    await tester.pumpAndSettle();
    expect(find.textContaining('kaydedildi'), findsNothing);
  });

  testWidgets('a stale picker cannot edit another login for the same account', (
    tester,
  ) async {
    repo.saved = on;
    await show(tester);
    await tap(tester, find.text('Başlangıç'));
    auth.login();
    await tester.pumpAndSettle();
    expect(picker, findsNothing);
    expect(find.textContaining('Oturum değişti'), findsOneWidget);
    expect(save, findsNothing);
    expect(repo.writes, isEmpty);
  });
}
