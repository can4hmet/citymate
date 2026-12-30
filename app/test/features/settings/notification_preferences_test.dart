import 'dart:async';

import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/settings/application/notification_controller.dart';
import 'package:citymate/features/settings/data/notification_repository.dart';
import 'package:citymate/features/settings/data/quiet_hours.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Auth extends AuthController {
  @override
  AuthState build() => const AuthState.guest();
  void login({bool mfa = false}) {
    state = AuthState.authenticated(
      const AppUser(
        id: 'self',
        displayName: 'Test',
        accountType: AccountType.user,
        isEmailConfirmed: true,
      ),
      sessionKey: Object(),
      registration: RegistrationStatus.accepted,
      requiresSecondFactor: mfa,
    );
  }
}

Map<String, dynamic> _response({
  bool push = true,
  QuietHours hours = const QuietHours(),
}) => {
  'premium': false,
  'can_email': true,
  'can_sms': false,
  'quiet_hours': hours.toJson(),
  'other': 'exclude',
  'topics': {
    for (final t in NoticeTopic.values)
      t.name: {
        'push': t != NoticeTopic.price && push,
        'email': false,
        'sms': false,
        'other': 'exclude',
      },
  },
};

class _Store implements NotificationRepository {
  int reads = 0;
  int writes = 0;
  bool push = true;
  bool offline = false;
  QuietHours hours = const QuietHours();
  bool loseReply = false;
  @override
  Future<NoticeSettings> saveQuietHours(
    AuthState session,
    QuietHours value,
  ) async {
    writes++;
    if (offline) throw StateError('offline');
    if (hold != null) return hold!.future;
    hours = value;
    if (loseReply) throw StateError('reply lost');
    return NoticeSettings.fromJson(_response(hours: value, push: push));
  }

  Completer<NoticeSettings>? hold;
  @override
  Future<NoticeSettings> load(AuthState session) async {
    reads++;
    return NoticeSettings.fromJson(_response(push: push, hours: hours));
  }

  @override
  Future<NoticeSettings> set(
    AuthState session,
    NoticeTopic topic,
    NoticeChannel channel, {
    required bool enabled,
  }) async {
    writes++;
    if (offline) throw StateError('offline');
    if (hold != null) return hold!.future;
    push = enabled;
    return NoticeSettings.fromJson(_response(push: enabled));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Auth auth;
  late _Store store;
  late ProviderContainer container;
  final provider = notificationControllerProvider;
  Object key() => container.read(authControllerProvider).sessionKey;
  Future<NoticeChange> change(Object id) => container
      .read(provider.notifier)
      .change(id, NoticeTopic.reply, NoticeChannel.push, enabled: false);
  setUp(() {
    auth = _Auth();
    store = _Store();
    container = ProviderContainer.test(
      overrides: [
        authControllerProvider.overrideWith(() => auth),
        notificationRepositoryProvider.overrideWithValue(store),
      ],
    )..read(authControllerProvider);
    auth.login();
    container.listen(provider, (_, _) {});
  });
  test('only recognized topic and channel values are exported', () async {
    final data = await container.read(provider.future);
    expect(data.toJson().toString(), isNot(contains('exclude')));
    expect(data.toJson()['topics'], hasLength(5));
    expect(
      () => NoticeSettings.fromJson(_response()..remove('topics')),
      throwsA(anything),
    );
  });
  test('email verification and premium eligibility remain separate', () async {
    final initial = await container.read(provider.future);
    expect(initial.available(NoticeTopic.reply, NoticeChannel.email), isTrue);
    expect(initial.available(NoticeTopic.price, NoticeChannel.push), isFalse);
    for (final pair in [
      (NoticeTopic.price, NoticeChannel.push),
      (NoticeTopic.business, NoticeChannel.sms),
    ]) {
      expect(
        await container
            .read(provider.notifier)
            .change(key(), pair.$1, pair.$2, enabled: true),
        NoticeChange.denied,
      );
    }
    expect(store.writes, 0);
  });
  test('a saved choice comes from the server and survives a reload', () async {
    final initial = await container.read(provider.future);
    expect(initial.isOn(NoticeTopic.reply, NoticeChannel.push), isTrue);
    expect(await change(key()), NoticeChange.saved);
    container.invalidate(provider);
    final next = await container.read(provider.future);
    expect(next.isOn(NoticeTopic.reply, NoticeChannel.push), isFalse);
  });
  test(
    'a session replacement invalidates delayed responses and stale taps',
    () async {
      await container.read(provider.future);
      final id = key();
      final hold = store.hold = Completer<NoticeSettings>();
      final first = change(id);
      expect((await container.read(provider.future)).saving, isTrue);
      expect(await change(id), NoticeChange.busy);
      auth.login();
      await container.read(provider.future);
      hold.complete(NoticeSettings.fromJson(_response(push: false)));
      expect(await first, NoticeChange.changed);
      expect(await change(id), NoticeChange.changed);
      expect(store.writes, 1);
      expect(
        (await container.read(
          provider.future,
        )).isOn(NoticeTopic.reply, NoticeChannel.push),
        isTrue,
      );
    },
  );
  test(
    'offline mutation does not signal saved and a retry is possible',
    () async {
      await container.read(provider.future);
      store.offline = true;
      expect(await change(key()), NoticeChange.failed);
      await container.read(provider.future);
      store.offline = false;
      expect(await change(key()), NoticeChange.saved);
    },
  );
  test('incomplete MFA and guests cannot request settings', () async {
    await container.read(provider.future);
    final before = store.reads;
    auth.login(mfa: true);
    await expectLater(container.read(provider.future), throwsA(anything));
    expect(store.reads, before);
    expect(canManageNotices(const AuthState.guest()), isFalse);
  });

  const night = QuietHours(
    enabled: true,
    startMinute: 1385,
    endMinute: 20,
    timeZone: 'Europe/Berlin',
  );
  Future<NoticeChange> save(QuietHours value) =>
      container.read(provider.notifier).saveQuietHours(key(), value);

  test(
    'midnight, leading zero and the full saved zone survive export',
    () async {
      final state = await container.read(provider.future);
      expect(state.quietHours, const QuietHours());
      expect(night.startLabel, '23:05');
      expect(night.endLabel, '00:20');
      expect(night.crossesMidnight, isTrue);
      expect(await save(night), NoticeChange.saved);
      container.invalidate(provider);
      expect(
        (await container.read(provider.future)).toJson()['quiet_hours'],
        night.toJson(),
      );
      expect(await save(night.copyWith(enabled: false)), NoticeChange.saved);
      expect(store.hours.startMinute, 1385);
      expect(store.hours.timeZone, 'Europe/Berlin');
    },
  );
  test('equal, out-of-range or malformed times cannot reach storage', () async {
    await container.read(provider.future);
    for (final bad in [
      night.copyWith(startMinute: 20),
      night.copyWith(startMinute: -1),
      night.copyWith(endMinute: 1440),
      night.copyWith(timeZone: 'UTC+03:00'),
    ]) {
      expect(await save(bad), NoticeChange.denied);
      expect(() => QuietHours.fromJson(bad.toJson()), throwsFormatException);
    }
    expect(store.writes, 0);
    final legacy = _response()..remove('quiet_hours');
    expect(NoticeSettings.fromJson(legacy).quietHours, isNull);
  });
  test(
    'a delayed schedule cannot replace a new session or race a channel write',
    () async {
      await container.read(provider.future);
      final pending = store.hold = Completer<NoticeSettings>();
      final saving = save(night);
      expect(await change(key()), NoticeChange.busy);
      auth.login();
      await container.read(provider.future);
      pending.complete(NoticeSettings.fromJson(_response(hours: night)));
      expect(await saving, NoticeChange.changed);
      expect(
        (await container.read(provider.future)).quietHours,
        const QuietHours(),
      );
    },
  );
  test(
    'recover a lost response from the account and avoid inventing offline saves',
    () async {
      await container.read(provider.future);
      store.offline = true;
      expect(await save(night), NoticeChange.failed);
      expect(
        (await container.read(provider.future)).quietHours,
        const QuietHours(),
      );
      store
        ..offline = false
        ..loseReply = true;
      expect(await save(night), NoticeChange.saved);
      expect((await container.read(provider.future)).quietHours, night);
    },
  );
  test('the device supplies a zone identifier, never a raw offset', () async {
    const bridge = MethodChannel('citymate/notifications');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    addTearDown(() => messenger.setMockMethodCallHandler(bridge, null));
    for (final example in [
      ('Asia/Kathmandu', 'Asia/Kathmandu'),
      ('Etc/GMT+3', 'Etc/GMT+3'),
      ('GMT', 'UTC'),
      ('GMT-0330', null),
      ('Europe/../Test', null),
    ]) {
      messenger.setMockMethodCallHandler(bridge, (call) async {
        expect(call.method, 'timeZone');
        expect(call.arguments, isNull);
        return example.$1;
      });
      container.invalidate(deviceTimeZoneProvider);
      expect(await container.read(deviceTimeZoneProvider.future), example.$2);
      await container.pump();
    }
  });
}
