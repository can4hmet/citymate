import 'dart:async';

import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/data/fake_auth_repository.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/settings/presentation/screens/settings_screen.dart';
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
  final writes = <String>[];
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
        ? user.copyWith(displayName: 'ipek', accountType: AccountType.business)
        : user;
  }

  @override
  Future<AppUser> updateDisplayName({
    required String userId,
    required String displayName,
  }) async {
    writes.add(displayName);
    final user = currentState.user!;
    expect(userId, user.id);
    await saving?.future;
    return user.copyWith(displayName: displayName);
  }
}

void main() {
  late _Profiles auth;
  final editor = find.byType(TextField);
  final row = find.text('Profil bilgileri');

  setUp(() {
    auth = _Profiles();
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

  testWidgets('320 x 640, dark, reduced motion, 180% text with keyboard', (
    tester,
  ) async {
    await showSettings(tester, small: true);
    await tap(tester, row);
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
