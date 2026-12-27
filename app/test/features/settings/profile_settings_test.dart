import 'dart:async';

import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/data/fake_auth_repository.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/domain/profile_avatar.dart';
import 'package:citymate/features/settings/data/avatar_picker.dart';
import 'package:citymate/features/settings/presentation/screens/settings_screen.dart';
import 'package:citymate/features/settings/presentation/widgets/profile_avatar_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Profiles extends FakeAuthRepository {
  _Profiles()
    : super(
        seed: const [
          SeedAccount(
            email: 'one@example.com',
            password: 'test',
            displayName: 'Old',
          ),
          SeedAccount(
            email: 'two@example.com',
            password: 'test',
            displayName: 'Deniz',
          ),
          SeedAccount(
            email: 'pending@example.com',
            password: 'test',
            displayName: 'Pending',
            hasAcceptedDocuments: false,
          ),
        ],
      );

  int reads = 0;
  final writes = <String?>[];
  final photos = <AvatarEdit?>[];
  ProfileAvatar? saved;
  Completer<void>? loading;
  Completer<void>? saving;
  Future<AppUser> login([String name = 'one']) =>
      signInWithEmail(email: '$name@example.com', password: 'test');

  @override
  Future<AppUser> readProfile(String userId) async {
    reads++;
    final user = currentState.user!;
    await loading?.future;
    return user.email == 'one@example.com'
        ? user.copyWith(
            displayName: 'ipek',
            accountType: AccountType.business,
            avatar: (value: saved),
          )
        : user;
  }

  @override
  Future<AppUser> updateProfile({
    required String userId,
    String? displayName,
    AvatarEdit? avatar,
  }) async {
    writes.add(displayName);
    photos.add(avatar);
    final user = currentState.user!;
    expect(userId, user.id);
    await saving?.future;
    if (avatar != null) saved = avatar.value;
    return user.copyWith(
      displayName: displayName ?? 'ipek',
      avatar: (value: saved),
    );
  }
}

void main() {
  late _Profiles auth;
  late Future<ProfileAvatar?> Function() pick;
  final photo = ProfileAvatar('A' * 112896);
  final replacement = ProfileAvatar('B' * 112896);
  final avatars = find.byType(ProfileAvatarView);
  ProfileAvatar? visible(WidgetTester tester) =>
      tester.widget<ProfileAvatarView>(avatars.last).avatar;
  final editor = find.byType(TextField);
  final row = find.text('Profil bilgileri');

  setUp(() {
    auth = _Profiles();
    pick = () async => photo;
    addTearDown(auth.dispose);
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> showSettings(
    WidgetTester tester, {
    bool guest = false,
    bool small = false,
  }) async {
    if (small) {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
    }
    if (!guest) await auth.login();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          avatarPickerProvider.overrideWithValue(() => pick()),
          sharedPreferencesProvider.overrideWithValue(
            await SharedPreferences.getInstance(),
          ),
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
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    if (target.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(target);
    }
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'guests, incomplete registration and recovery never fetch profiles',
    (tester) async {
      await auth.resolveStoredSession();
      await showSettings(tester, guest: true);
      expect(find.text('Misafir'), findsOneWidget);
      expect(row, findsNothing);
      await auth.login('pending');
      await tester.pumpAndSettle();
      expect(row, findsNothing);
      await auth.sendPasswordReset('one@example.com');
      await auth.verifyPasswordResetCode(
        email: 'one@example.com',
        code: FakeAuthRepository.validCode,
      );
      await tester.pumpAndSettle();
      expect(row, findsNothing);
      expect(auth.reads, 0);
    },
  );

  testWidgets(
    'no metadata on load or failure, retry reads the canonical name and type',
    (tester) async {
      auth.loading = Completer<void>();
      await showSettings(tester);
      expect(find.text('Old'), findsNothing);
      expect(find.text('Profil yükleniyor…'), findsOneWidget);
      auth.loading!.completeError(const AuthFailure.network());
      await tester.pumpAndSettle();
      expect(find.text('Old'), findsNothing);
      expect(find.text('Şifre değiştir'), findsOneWidget);
      auth.loading = null;
      await tap(tester, find.text('Tekrar dene'));
      expect(find.text('ipek'), findsOneWidget);
      expect(find.text('İ'), findsOneWidget);
      expect(find.text('İşletme hesabı'), findsOneWidget);
      expect(find.text('İşletme hesabı başvurusu'), findsNothing);
      await tap(tester, row);
      expect(tester.widget<TextField>(editor).controller!.text, 'ipek');
      expect(find.text('Fotoğraf seç'), findsOneWidget);
      await tester.enterText(editor, ' ipek ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tap(tester, find.text('Vazgeç'));
      expect(auth.writes, isEmpty);
    },
  );

  testWidgets(
    'validation, duplicate keyboard submit and retry preserve the draft',
    (tester) async {
      await showSettings(tester);
      await tap(tester, row);
      await tester.enterText(editor, 'A');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Adınız en az 2 karakter olmalı.'), findsOneWidget);
      expect(auth.writes, isEmpty);
      auth.saving = Completer<void>();
      await tester.enterText(editor, '  Çağrı  ');
      await tester.pumpAndSettle();
      final submit = tester.widget<TextField>(editor).onSubmitted!;
      submit('Çağrı');
      submit('Çağrı');
      await tester.pump();
      expect(auth.writes, ['Çağrı']);
      expect(tester.widget<TextField>(editor).enabled, isFalse);
      auth.saving!.completeError(const AuthFailure.network());
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(editor).controller!.text, '  Çağrı  ');
      expect(find.textContaining('bağlantı'), findsWidgets);
      auth.saving = null;
      await tap(tester, find.text('Kaydet'));
      expect(editor, findsNothing);
      expect(find.text('Çağrı'), findsOneWidget);
      expect(find.text('Ç'), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(auth.reads, 1);
    },
  );

  testWidgets(
    'save keeps the draft through back, outside tap and drag until the result',
    (tester) async {
      await showSettings(tester);
      await tap(tester, row);
      await tester.enterText(editor, 'Ada');
      await tester.pumpAndSettle();
      final saving = auth.saving = Completer<void>();
      await tester.tap(find.text('Kaydet'));
      await tester.pump();
      expect(auth.writes, ['Ada']);
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(seconds: 1));
      expect(editor, findsOneWidget);
      await tester.tapAt(const Offset(20, 20));
      await tester.pump(const Duration(seconds: 1));
      expect(editor, findsOneWidget);
      await tester.flingFrom(
        tester.getRect(find.byType(BottomSheet)).topCenter +
            const Offset(0, 10),
        const Offset(0, 320),
        1400,
      );
      await tester.pump(const Duration(seconds: 1));
      expect(editor, findsOneWidget);
      saving.completeError(const AuthFailure.network());
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(editor).controller!.text, 'Ada');
      expect(find.textContaining('bağlantı'), findsWidgets);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(editor, findsNothing);
    },
  );

  testWidgets('late read and write cannot reveal or dismiss another session', (
    tester,
  ) async {
    final pending = auth.loading = Completer<void>();
    await showSettings(tester);
    auth.loading = null;
    await auth.login('two');
    await tester.pumpAndSettle();
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.text('ipek'), findsNothing);
    expect(find.text('Deniz'), findsOneWidget);
    await tap(tester, row);
    await tester.enterText(editor, 'Gizli');
    await tester.pumpAndSettle();
    auth.saving = Completer<void>();
    await tester.tap(find.text('Kaydet'));
    await tester.pump();
    await auth.login();
    await tester.pumpAndSettle();
    expect(editor, findsNothing);
    await tap(tester, row);
    auth.saving!.complete();
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(editor).controller!.text, 'ipek');
    expect(find.text('Gizli'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    await auth.signOut();
    await tester.pumpAndSettle();
    expect(editor, findsNothing);
    expect(row, findsNothing);
  });

  testWidgets('a late failure cannot restore the previous account', (
    tester,
  ) async {
    await showSettings(tester);
    await tap(tester, row);
    await tester.enterText(editor, 'Kaydedilmedi');
    await tester.pumpAndSettle();
    final saving = auth.saving = Completer<void>();
    await tester.tap(find.text('Kaydet'));
    await tester.pump();
    expect(auth.writes, ['Kaydedilmedi']);
    await auth.login('two');
    await tester.pumpAndSettle();
    expect(find.text('Deniz'), findsOneWidget);
    saving.completeError(const AuthFailure.network());
    await tester.pumpAndSettle();
    expect(find.text('Deniz'), findsOneWidget);
    expect(find.text('ipek'), findsNothing);
    expect(editor, findsNothing);
  });

  testWidgets('a new login with the same id ignores a stale save', (
    tester,
  ) async {
    await showSettings(tester);
    await tap(tester, row);
    await tester.enterText(editor, 'Önceki oturum');
    await tester.pumpAndSettle();
    final saving = auth.saving = Completer<void>();
    await tester.tap(find.text('Kaydet'));
    await tester.pump();
    expect(auth.writes, ['Önceki oturum']);
    await auth.signOut();
    await tester.pumpAndSettle();
    await auth.login();
    await tester.pumpAndSettle();
    saving.complete();
    await tester.pumpAndSettle();
    expect(find.text('ipek'), findsOneWidget);
    expect(find.text('Önceki oturum'), findsNothing);
    expect(editor, findsNothing);
  });

  testWidgets('cancel drops edits, a cancelled selection preserves the draft', (
    tester,
  ) async {
    await showSettings(tester);
    await tap(tester, row);
    await tap(tester, find.text('Fotoğraf seç'));
    expect(visible(tester), photo);
    expect(tester.widget<ProfileAvatarView>(avatars.first).avatar, isNull);
    pick = () async => null;
    await tap(tester, find.text('Değiştir'));
    expect(visible(tester), photo);
    await tap(tester, find.text('Vazgeç'));
    expect(auth.writes, isEmpty);
    expect(visible(tester), isNull);
    expect(find.text('İ'), findsOneWidget);
  });

  testWidgets('permission and file errors retain the previous photo', (
    tester,
  ) async {
    auth.saved = photo;
    await showSettings(tester);
    await tap(tester, row);
    for (final entry in {
      AvatarPickerFailure.denied: 'ayarlarından izin',
      AvatarPickerFailure.tooLarge: 'büyük',
      AvatarPickerFailure.invalid: 'okunamadı',
    }.entries) {
      pick = () async => throw entry.key;
      await tap(tester, find.text('Değiştir'));
      expect(find.textContaining(entry.value), findsOneWidget);
      // Sampled light sheet over the dimmed Settings screen.
      const sheet = Color(0xFFC7CED7);
      for (final label in [
        find.text('Kaldır'),
        find.textContaining(entry.value),
      ]) {
        final ink = tester.widget<Text>(label).style!.color!;
        expect(
          (sheet.computeLuminance() + .05) / (ink.computeLuminance() + .05),
          greaterThanOrEqualTo(4.5),
        );
      }
      expect(visible(tester), photo);
    }
    await tap(tester, find.text('Kaldır'));
    await tap(tester, find.text('Kaydet'));
    expect(auth.writes, [null]);
    expect(auth.photos, [
      (value: null),
    ]);
    expect(visible(tester), isNull);
    expect(find.text('İ'), findsOneWidget);
  });

  testWidgets('save retries both fields, a later photo change omits the name', (
    tester,
  ) async {
    await showSettings(tester);
    await tap(tester, row);
    await tap(tester, find.text('Fotoğraf seç'));
    await tester.enterText(editor, 'Çağrı');
    await tester.pumpAndSettle();
    final pending = auth.saving = Completer<void>();
    await tester.tap(find.text('Kaydet'));
    await tester.pump();
    pending.completeError(const AuthFailure.network());
    await tester.pumpAndSettle();
    expect(visible(tester), photo);
    expect(find.textContaining('bağlantı'), findsOneWidget);
    auth.saving = null;
    await tap(tester, find.text('Kaydet'));
    expect(visible(tester), photo);
    expect(find.text('Çağrı'), findsOneWidget);
    await tap(tester, row);
    pick = () async => replacement;
    await tap(tester, find.text('Değiştir'));
    await tap(tester, find.text('Kaydet'));
    expect(auth.writes, ['Çağrı', 'Çağrı', null]);
    expect(auth.photos, [
      (value: photo),
      (value: photo),
      (value: replacement),
    ]);
    expect(visible(tester), replacement);
  });

  testWidgets('a pending selection cannot follow a session change', (
    tester,
  ) async {
    final pending = Completer<ProfileAvatar?>();
    pick = () => pending.future;
    await showSettings(tester);
    await tap(tester, row);
    await tester.tap(find.text('Fotoğraf seç'));
    await tester.pump();
    expect(tester.widget<TextField>(editor).enabled, isFalse);
    await auth.login('two');
    await tester.pumpAndSettle();
    expect(editor, findsNothing);
    await tap(tester, row);
    pending.complete(photo);
    await tester.pumpAndSettle();
    expect(visible(tester), isNull);
    expect(auth.writes, isEmpty);
  });

  testWidgets('320 x 640, dark, reduced motion, 180% text with keyboard', (
    tester,
  ) async {
    await showSettings(tester, small: true);
    await tap(tester, row);
    await tap(tester, find.text('Fotoğraf seç'));
    expect(visible(tester), photo);
    expect(find.bySemanticsLabel('Profil fotoğrafı'), findsOneWidget);
    tester.view.viewInsets = FakeViewPadding(
      bottom: 280 * tester.view.devicePixelRatio,
    );
    addTearDown(tester.view.resetViewInsets);
    await tester.enterText(editor, 'İ' * 61);
    await tester.pumpAndSettle();
    expect(find.text('Adınız en fazla 60 karakter olabilir.'), findsOneWidget);
    await tester.enterText(editor, 'Ş' * 60);
    await tester.pumpAndSettle();
    await tap(tester, find.text('Kaydet'));
    expect(find.text('Ş' * 60), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
