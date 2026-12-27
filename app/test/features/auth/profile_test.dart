import 'dart:convert';
import 'dart:io';

import 'package:citymate/features/auth/data/fake_auth_repository.dart';
import 'package:citymate/features/auth/data/supabase_auth_repository.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/domain/profile_avatar.dart';
import 'package:citymate/features/auth/presentation/form_validators.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

void main() {
  test(
    'display names use trimmed Unicode scalar length and visible content',
    () {
      for (final value in [
        null,
        '',
        '  A  ',
        '😀',
        '😀' * 61,
        'Ç' * 61,
        '\u200b\u00ad',
        '\ufe0f\u2800',
        '\u3164\u2060',
        '\u200d\u200c',
        'A\u0000B',
        'A\u0085B',
        'A\u061cB',
        'A\u200eB',
        'A\u2028B',
        'A\u202eB',
        'A\u2069B',
        'A\nB',
      ]) {
        expect(validateDisplayName(value), isNotNull, reason: value);
      }
      for (final value in [
        ' İğ ',
        '\ufeffÇınar\u00a0',
        'A😀',
        '😀' * 60,
        '👨‍👩‍👧',
      ]) {
        expect(validateDisplayName(value), isNull, reason: value);
      }
    },
  );

  test(
    'fake updates only its owner and retains the name through sign-in',
    () async {
      const seed = SeedAccount(
        email: 'a@example.com',
        password: 'test',
        displayName: 'Ada',
      );
      final repository = FakeAuthRepository(seed: const [seed]);
      addTearDown(repository.dispose);
      Future<AppUser> signIn() => repository.signInWithEmail(
        email: seed.email,
        password: seed.password,
      );
      final user = await signIn();
      Future<AppUser> save(String id, String name) =>
          repository.updateProfile(userId: id, displayName: name);
      await expectLater(
        save('other', 'Can'),
        throwsA(isA<InvalidCredentialsFailure>()),
      );
      await expectLater(save(user.id, ' '), throwsA(isA<AuthFailure>()));
      expect(
        await save(user.id, '  Çınar  '),
        user.copyWith(displayName: 'Çınar'),
      );
      expect((await repository.readProfile(user.id)).displayName, 'Çınar');
      final photo = ProfileAvatar('A' * 112896);
      await repository.updateProfile(
        userId: user.id,
        avatar: (value: photo),
      );
      expect((await save(user.id, 'Çınar')).avatar, photo);
      await repository.signOut();
      await expectLater(
        repository.readProfile(user.id),
        throwsA(isA<InvalidCredentialsFailure>()),
      );
      expect((await signIn()).displayName, 'Çınar');
      expect((await repository.readProfile(user.id)).avatar, photo);
      final cleared = await repository.updateProfile(
        userId: user.id,
        avatar: (value: null),
      );
      expect(cleared.avatar, isNull);
      expect(cleared.displayName, 'Çınar');
    },
  );

  group('Supabase profile', () {
    late HttpServer server;
    late sb.SupabaseClient client;
    late SupabaseAuthRepository repository;

    Future<void> signIn(String id) => client.auth.setInitialSession(
      jsonEncode({
        'access_token': 'test',
        'token_type': 'bearer',
        'user': {
          'id': id,
          'email': 'a@example.com',
          'email_confirmed_at': '2026-01-01T00:00:00Z',
          'user_metadata': {'display_name': 'Old', 'account_type': 12},
        },
      }),
    );

    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      client = sb.SupabaseClient('http://127.0.0.1:${server.port}', 'test');
      addTearDown(client.dispose);
      repository = SupabaseAuthRepository(client);
      addTearDown(repository.dispose);
      await signIn('one');
    });

    const row = {
      'id': 'one',
      'display_name': 'Ece',
      'account_type': 'business',
    };
    Future<AppUser> save() =>
        repository.updateProfile(userId: 'one', displayName: '  İpek  ');

    test(
      'reads and patches just the owner, trusts returned profile and session email',
      () async {
        final requests = <String>[];
        server.listen((request) async {
          requests.add(request.method);
          expect(request.uri.path, '/rest/v1/profiles');
          expect(request.uri.queryParameters, {
            'id': 'eq.one',
            'select': 'id,display_name,account_type,avatar_rgb',
          });
          final body = await utf8.decoder.bind(request).join();
          if (request.method == 'PATCH') {
            expect(jsonDecode(body), {'display_name': 'İpek'});
          }
          request.response
            ..headers.contentType = ContentType.json
            ..write(
              jsonEncode(
                request.method == 'GET'
                    ? row
                    : {...row, 'display_name': 'İpek'},
              ),
            );
          await request.response.close();
        });
        await expectLater(
          repository.readProfile('two'),
          throwsA(isA<InvalidCredentialsFailure>()),
        );
        await expectLater(
          repository.updateProfile(userId: 'two', displayName: 'Ece'),
          throwsA(isA<InvalidCredentialsFailure>()),
        );
        final session = repository.currentState;
        final profile = await repository.readProfile('one');
        expect(
          profile,
          const AppUser(
            id: 'one',
            displayName: 'Ece',
            accountType: AccountType.business,
            email: 'a@example.com',
            isEmailConfirmed: true,
          ),
        );
        expect(await save(), profile.copyWith(displayName: 'İpek'));
        expect(repository.currentState, same(session));
        expect(requests, ['GET', 'PATCH']);
      },
    );

    test(
      'one PATCH sends only edits and explicit null clears the photo',
      () async {
        final photo = ProfileAvatar('/+AZ' * 28224);
        final other = ProfileAvatar('B' * 112896);
        final patches = <Object?>[];
        server.listen((request) async {
          expect(request.method, 'PATCH');
          expect(request.uri.queryParameters['id'], 'eq.one');
          final patch =
              jsonDecode(await utf8.decoder.bind(request).join())
                  as Map<String, dynamic>;
          patches.add(patch);
          request.response
            ..headers.contentType = ContentType.json
            ..write(jsonEncode({...row, ...patch}));
          await request.response.close();
        });
        await expectLater(
          repository.updateProfile(userId: 'one'),
          throwsA(isA<AuthFailure>()),
        );
        await expectLater(
          repository.updateProfile(userId: 'two', avatar: (value: photo)),
          throwsA(isA<InvalidCredentialsFailure>()),
        );
        await expectLater(
          repository.updateProfile(
            userId: 'one',
            displayName: ' ',
            avatar: (value: photo),
          ),
          throwsA(isA<AuthFailure>()),
        );
        final updated = await repository.updateProfile(
          userId: 'one',
          displayName: ' Zeynep ',
          avatar: (value: photo),
        );
        expect(updated.avatar, photo);
        expect(updated.copyWith(displayName: 'A').avatar, photo);
        expect(
          updated.copyWith(
            avatar: (value: null),
          ),
          isNot(updated),
        );
        expect(updated.toString(), isNot(contains('/+AZ')));
        expect(
          (await repository.updateProfile(
            userId: 'one',
            avatar: (value: other),
          )).avatar,
          other,
        );
        expect(
          (await repository.updateProfile(
            userId: 'one',
            avatar: (value: null),
          )).avatar,
          isNull,
        );
        expect(patches, [
          {'avatar_rgb': photo.encoded, 'display_name': 'Zeynep'},
          {'avatar_rgb': other.encoded},
          {'avatar_rgb': null},
        ]);
      },
    );

    test('missing, malformed and wrong-owner results never succeed', () async {
      final rows = <Object>[
        [],
        {...row, 'id': 'two'},
        {'id': 'one'},
        {...row, 'avatar_rgb': 17},
        {...row, 'avatar_rgb': 'invalid'},
      ];
      server.listen((request) async {
        await request.drain<void>();
        request.response
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(rows.removeAt(0)));
        await request.response.close();
      });
      await expectLater(save(), throwsA(isA<AuthFailure>()));
      await expectLater(save(), throwsA(isA<AuthFailure>()));
      for (var i = 0; i < 3; i++) {
        await expectLater(
          repository.readProfile('one'),
          throwsA(isA<AuthFailure>()),
        );
      }
    });

    for (final write in [false, true]) {
      test(
        'session change invalidates a delayed ${write ? "write" : "read"}',
        () async {
          server.listen((request) async {
            await request.drain<void>();
            await signIn('two');
            request.response
              ..headers.contentType = ContentType.json
              ..write(jsonEncode(row));
            await request.response.close();
          });
          await expectLater(
            write ? save() : repository.readProfile('one'),
            throwsA(isA<InvalidCredentialsFailure>()),
          );
        },
      );
    }
  });
}
