import 'dart:async';

import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/settings/application/notification_controller.dart';
import 'package:citymate/features/settings/data/notification_repository.dart';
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

Map<String, dynamic> _response({bool push = true}) => {
  'premium': false,
  'can_email': true,
  'can_sms': false,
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
  Completer<NoticeSettings>? hold;
  @override
  Future<NoticeSettings> load(AuthState session) async {
    reads++;
    return NoticeSettings.fromJson(_response(push: push));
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
}
