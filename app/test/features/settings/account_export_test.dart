import 'dart:async';
import 'dart:convert';

import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/settings/data/account_export.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

AuthState _login({bool secondFactor = false}) => AuthState.authenticated(
  const AppUser(
    id: 'self',
    displayName: 'Çiğdem',
    accountType: AccountType.user,
    isEmailConfirmed: true,
  ),
  sessionKey: Object(),
  registration: RegistrationStatus.accepted,
  requiresSecondFactor: secondFactor,
);

typedef _Json = Map<String, dynamic>;

class _Api implements ExportApi {
  final offsets = <int>[];
  bool fail = false;
  bool valid = true;
  bool changed = false;
  bool incomplete = false;
  bool legacy = false;
  bool priceEligible = false;
  void Function()? beforeReply;
  String owner = 'self';
  String? avatar;
  final reviewCount = 21;
  int reportCount = 0;
  bool omitSecondReportPage = false;
  int verified = 0;
  @override
  Future<bool> verify(AuthState session) async {
    verified++;
    beforeReply?.call();
    return valid;
  }

  @override
  Future<_Json> page(AuthState session, int offset) async {
    offsets.add(offset);
    if (fail) throw StateError('offline');
    return {
      'owner_id': owner,
      if (offset == 0 && !legacy)
        'premium_status': {
          'status': 'expired',
          'checked_at': '2026-12-30T20:00:00Z',
          'starts_at': '2026-11-30T20:00:00Z',
          'expires_at': '2026-12-30T20:00:00Z',
          'revoked_at': null,
          'extra': 'exclude',
        },
      if (offset == 0)
        'notification_preferences': {
          'quiet_hours': {
            'enabled': true,
            'start_minute': 1290,
            'end_minute': 510,
            'time_zone': 'Europe/Istanbul',
            'secret': 'exclude',
          },
          'premium': priceEligible,
          'can_email': true,
          'can_sms': false,
          'topics': {
            for (final tag in [
              'appointment',
              'business',
              'reply',
              'pharmacy',
              'price',
            ])
              tag: {
                'push': tag != 'price',
                'email': false,
                'sms': false,
                'extra': 'exclude',
              },
          },
        },
      'private_token': 'exclude',
      'profile': offset > 0
          ? null
          : {
              'display_name': 'Çiğdem',
              'account_type': 'user',
              'avatar_rgb': avatar,
              'created_at': '2026-01-02',
              'updated_at': '2026-01-03',
              'email': 'test@example.org',
              'email_confirmed_at': '2026-01-03',
              'phone': null,
              'phone_confirmed_at': null,
              'providers': ['email'],
              'mfa_enabled': true,
              'map_location_enabled': false,
              'raw_user_meta_data': 'exclude',
            },
      'totals': {
        'reviews': changed && offset > 0 ? 20 : reviewCount,
        'consents': 0,
        'blocks': 0,
        if (!legacy) 'reports': reportCount,
        'sessions': 1,
      },
      'reviews': [
        for (
          var i = offset;
          i < offset + 20 && i < reviewCount && (!incomplete || i < 20);
          i++
        )
          {
            'review_id': 'r$i',
            'place_id': 'p1',
            'body': 'Yorum $i',
            'published_at': null,
            'author_label': 'Yolcu',
            'author_id': 'exclude',
          },
      ],
      'sessions': [
        if (offset == 0)
          {
            'platform': 'android',
            'started_at': '2026-01-02',
            'refreshed_at': null,
            'is_current': true,
            'ip': 'exclude',
          },
      ],
      'consents': <dynamic>[],
      'blocks': <dynamic>[],
      if (!legacy && !(omitSecondReportPage && offset > 0))
        'reports': [
          for (var i = offset; i < offset + 20 && i < reportCount; i++)
            {
              'receipt': 'CM-${i.toString().padLeft(12, '0')}',
              'topic': 'map',
              'description': 'Harita açılmıyor $i',
              'status': 'open',
              'created_at': '2026-12-30T20:00:00Z',
              'request_id': 'exclude',
              'internal_notes': 'exclude',
            },
        ],
    };
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const channel = MethodChannel('citymate/account_export');
  late AuthState current;
  late _Api api;
  late AccountExporter export;
  late List<String> calls;
  late Uint8List? file;
  late bool cancelled;
  late bool writable;
  late bool unlocked;
  late bool alive;
  late Future<void> Function() afterPicker;
  late Future<void> Function() beforeWrite;
  Future<ExportResult> save() => export.save(current, () => alive);
  setUp(() {
    current = _login();
    api = _Api();
    cancelled = false;
    writable = true;
    unlocked = true;
    alive = true;
    file = null;
    calls = [];
    afterPicker = () async {};
    beforeWrite = () async {};
    export = AccountExporter(api, () => current, unlocked: () => unlocked);
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      switch (call.method) {
        case 'choose':
          await afterPicker();
          return !cancelled;
        case 'write':
          if (!writable) throw PlatformException(code: 'storage');
          await beforeWrite();
          expect(call.arguments, isA<int>());
          final message = channel.codec.encodeMethodCall(
            MethodCall('payload', call.arguments),
          );
          final response = await messenger.handlePlatformMessage(
            channel.name,
            message,
            null,
          );
          file = channel.codec.decodeEnvelope(response!) as Uint8List?;
          return file != null;
        case 'discard':
          return null;
        default:
          throw UnimplementedError();
      }
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));
  test(
    'a complete UTF-8 file includes all pages and only permitted fields',
    () async {
      expect(await save(), ExportResult.saved);
      expect(api.offsets, [0, 20]);
      expect(api.verified, 1);
      expect(calls, ['choose', 'write']);
      final contents = utf8.decode(file!);
      expect(contents, isNot(contains('exclude')));
      final data = jsonDecode(contents) as _Json;
      expect((data['profile'] as _Json)['display_name'], 'Çiğdem');
      expect(data['premium_status'], {
        'status': 'expired',
        'checked_at': '2026-12-30T20:00:00.000Z',
        'starts_at': '2026-11-30T20:00:00.000Z',
        'expires_at': '2026-12-30T20:00:00.000Z',
        'revoked_at': null,
      });
      final preferences = data['notification_preferences'] as _Json;
      expect(preferences['quiet_hours'], {
        'enabled': true,
        'start_minute': 1290,
        'end_minute': 510,
        'time_zone': 'Europe/Istanbul',
      });
      expect((preferences['topics'] as _Json)['reply'], {
        'push': true,
        'email': false,
        'sms': false,
      });
      expect(data['reviews'], hasLength(21));
      expect(((data['reviews'] as List)[20] as _Json)['body'], 'Yorum 20');
      expect(data['blocks'], isEmpty);
      expect((data['profile'] as _Json)['avatar_png_base64'], isNull);
    },
  );
  test(
    'the thumbnail becomes a standard PNG with no session metadata',
    () async {
      api.avatar = base64Encode(Uint8List(168 * 168 * 3));
      expect(await save(), ExportResult.saved);
      final data = jsonDecode(utf8.decode(file!)) as _Json;
      final png = base64Decode(
        (data['profile'] as _Json)['avatar_png_base64'] as String,
      );
      expect(png.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
      expect(data['profile'], isNot(contains('avatar_rgb')));
    },
  );
  test('report pages extend the export but private fields stay out', () async {
    api.reportCount = 41;
    expect(await save(), ExportResult.saved);
    expect(api.offsets, [0, 20, 40]);
    final contents = utf8.decode(file!);
    expect(contents, isNot(contains('exclude')));
    final rows = (jsonDecode(contents) as _Json)['reports'] as List;
    expect(rows, hasLength(41));
    expect(rows.last, {
      'receipt': 'CM-000000000040',
      'topic': 'map',
      'description': 'Harita açılmıyor 40',
      'status': 'open',
      'created_at': '2026-12-30T20:00:00Z',
    });
  });
  test('an incomplete report page cannot produce a partial file', () async {
    api
      ..reportCount = 21
      ..omitSecondReportPage = true;
    expect(await save(), ExportResult.failed);
    expect(file, isNull);
    expect(calls, isEmpty);
  });
  test('a legacy export does not invent subscription dates', () async {
    api.legacy = true;
    expect(await save(), ExportResult.saved);
    final data = jsonDecode(utf8.decode(file!)) as _Json;
    expect(data, isNot(contains('premium_status')));
    expect(data, isNot(contains('reports')));
    expect((data['notification_preferences'] as _Json)['premium'], isFalse);
  });

  test(
    'inconsistent Premium and notification snapshots cannot be exported',
    () async {
      api.priceEligible = true;
      expect(await save(), ExportResult.failed);
      expect(calls, isEmpty);
    },
  );

  test('cancelling never writes or reports success', () async {
    cancelled = true;
    expect(await save(), ExportResult.cancelled);
    expect(calls, ['choose']);
  });
  test(
    'offline, inconsistent page or a foreign result never reach the picker',
    () async {
      api.fail = true;
      expect(await save(), ExportResult.failed);
      api
        ..fail = false
        ..changed = true;
      expect(await save(), ExportResult.failed);
      api
        ..changed = false
        ..owner = 'other';
      expect(await save(), isNot(ExportResult.saved));
      expect(calls, isEmpty);
    },
  );
  test('an incomplete last page never produces a partial file', () async {
    api.incomplete = true;
    expect(await save(), ExportResult.failed);
    expect(api.offsets, [0, 20]);
    expect(calls, isEmpty);
  });
  test(
    'a new login while revalidating cannot receive a prior export',
    () async {
      api.beforeReply = () => current = _login();
      expect(await save(), ExportResult.changed);
      expect(calls, ['choose', 'write', 'discard']);
      expect(file, isNull);
    },
  );
  test(
    'a slow destination gets no bytes after a switch or leaving the screen',
    () async {
      beforeWrite = () async {
        current = _login();
      };
      expect(await save(), ExportResult.changed);
      expect(file, isNull);
      beforeWrite = () async {
        alive = false;
      };
      expect(await save(), ExportResult.changed);
      expect(file, isNull);
    },
  );
  test('no export for guests, incomplete MFA or a locked app', () async {
    for (final state in [const AuthState.guest(), _login(secondFactor: true)]) {
      current = state;
      expect(await save(), isNot(ExportResult.saved));
    }
    current = _login();
    unlocked = false;
    expect(await save(), isNot(ExportResult.saved));
    expect(api.offsets, isEmpty);
  });
  test(
    'same account new login and page disposal abandon a chosen file',
    () async {
      afterPicker = () async {
        current = _login();
      };
      expect(await save(), ExportResult.changed);
      afterPicker = () async {
        alive = false;
      };
      expect(await save(), ExportResult.changed);
      expect(calls, ['choose', 'discard', 'choose', 'discard']);
    },
  );
  test(
    'revoked session or disk error discards destination and allows retry',
    () async {
      api.valid = false;
      expect(await save(), isNot(ExportResult.saved));
      expect(calls, ['choose', 'write', 'discard']);
      api.valid = true;
      writable = false;
      expect(await save(), ExportResult.failed);
      expect(calls.last, 'discard');
      writable = true;
      expect(await save(), ExportResult.saved);
    },
  );
  test('only one save in flight, no write while the app is locked', () async {
    final picked = Completer<void>();
    final resume = Completer<void>();
    afterPicker = () async {
      unlocked = false;
      picked.complete();
      await resume.future;
    };
    final first = save();
    await picked.future;
    expect(await save(), isNot(ExportResult.saved));
    resume.complete();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(file, isNull);
    unlocked = true;
    expect(await first, ExportResult.saved);
    expect(calls, ['choose', 'write']);
  });
}
