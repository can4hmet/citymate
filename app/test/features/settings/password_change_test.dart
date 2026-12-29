import 'dart:async';

import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/data/fake_auth_repository.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/domain/password_policy.dart';
import 'package:citymate/features/auth/presentation/widgets/password_strength_meter.dart';
import 'package:citymate/features/settings/presentation/screens/account_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _old = ' Şifre987 ';
const _replacement = ' Şifre765 ';

class _Auth extends FakeAuthRepository {
  _Auth()
    : super(
        seed: const [
          SeedAccount(
            email: 'one@example.com',
            password: _old,
            displayName: 'Ada',
          ),
          SeedAccount(
            email: 'pending@example.com',
            password: _old,
            displayName: 'Ece',
            hasAcceptedDocuments: false,
          ),
        ],
      );

  int changes = 0;
  AuthFailure? error;
  Completer<void>? pending;

  @override
  Future<void> changePassword({
    required String userId,
    required String currentPassword,
    required String newPassword,
  }) async {
    changes++;
    if (userId != currentState.user?.id || currentPassword != _old) {
      throw const AuthFailure.invalidCredentials();
    }
    if (newPassword != _replacement) throw const AuthFailure.weakPassword();
    if (error case final failure?) throw failure;
    await pending?.future;
  }

  Future<void> login([String name = 'one']) async {
    await signInWithEmail(email: '$name@example.com', password: _old);
  }
}

void main() {
  late _Auth auth;
  final row = find.text('Şifre değiştir');
  final fields = find.byType(TextField);
  final save = find.text('Şifreyi değiştir');
  final saved = find.text('Şifren güncellendi.');
  setUp(() {
    auth = _Auth();
    addTearDown(auth.dispose);
  });

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.pumpAndSettle();
    if (target.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(target);
    }
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> show(
    WidgetTester tester, {
    bool small = false,
    bool guest = false,
  }) async {
    if (small) {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
    }
    if (guest) {
      await auth.resolveStoredSession();
    } else {
      await auth.login();
    }
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(auth)],
        child: MaterialApp(
          theme: small ? AppTheme.dark() : AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(small ? 1.8 : 1),
              disableAnimations: small,
            ),
            child: child!,
          ),
          home: const AccountSettings(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (!guest) await tap(tester, row);
  }

  TextField current(WidgetTester tester) =>
      tester.widget<TextField>(fields.first);
  TextField replacement(WidgetTester tester) =>
      tester.widget<TextField>(fields.last);

  Future<void> fill(WidgetTester tester) async {
    await tester.enterText(fields.first, _old);
    await tester.enterText(fields.last, _replacement);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'password masks independently and accepts only a new policy-compliant value',
    (tester) async {
      await show(tester);
      expect(fields, findsNWidgets(2));
      expect(find.byType(PasswordStrengthMeter), findsOneWidget);
      expect(current(tester).obscureText, isTrue);
      expect(replacement(tester).obscureText, isTrue);
      await tap(tester, find.byTooltip('Mevcut şifreyi göster'));
      expect(current(tester).obscureText, isFalse);
      expect(current(tester).enableSuggestions, isFalse);
      expect(current(tester).enableIMEPersonalizedLearning, isFalse);
      expect(replacement(tester).obscureText, isTrue);
      await tap(tester, find.byTooltip('Mevcut şifreyi gizle'));
      await tester.enterText(fields.first, _old);
      await tester.enterText(fields.last, 'harfler');
      await tap(tester, save);
      expect(find.text(PasswordPolicy.hintFor('harfler')), findsOneWidget);
      expect(auth.changes, 0);
      await tester.enterText(fields.last, _old);
      await tap(tester, save);
      expect(find.textContaining('farklı olmalı'), findsOneWidget);
      expect(auth.changes, 0);
      await tester.enterText(fields.last, _replacement);
      await tester.pumpAndSettle();
      expect(find.text('Şifre yeterli'), findsOneWidget);
      await tap(tester, save);
      expect(auth.changes, 1);
      expect(saved, findsOneWidget);
      expect(fields, findsNothing);
    },
  );

  testWidgets(
    'password current failure, weak response and network retry stay private',
    (tester) async {
      await show(tester);
      await tester.enterText(fields.first, 'incorrect');
      await tester.enterText(fields.last, _replacement);
      await tap(tester, save);
      expect(
        find.textContaining('Mevcut şifren doğrulanamadı.'),
        findsOneWidget,
      );
      expect(current(tester).controller!.text, isEmpty);
      expect(replacement(tester).controller!.text.isNotEmpty, isTrue);
      await tester.enterText(fields.first, _old);
      auth.error = const AuthFailure.weakPassword();
      await tap(tester, save);
      expect(find.textContaining('daha güçlü'), findsOneWidget);
      auth.error = const AuthFailure.network();
      await tap(tester, save);
      expect(find.textContaining('bağlantı'), findsOneWidget);
      auth.error = const AuthFailure.rateLimited();
      await tap(tester, save);
      expect(find.textContaining('Çok fazla deneme'), findsOneWidget);
      auth.error = const AuthFailure.unexpected('never-show');
      await tap(tester, save);
      expect(find.textContaining('never-show'), findsNothing);
      expect(find.textContaining('değiştirilemedi'), findsOneWidget);
      auth.error = null;
      await tap(tester, save);
      expect(saved, findsOneWidget);
    },
  );

  testWidgets('password timeout permits leaving without a false confirmation', (
    tester,
  ) async {
    await show(tester);
    await fill(tester);
    final changing = auth.pending = Completer<void>();
    replacement(tester).onSubmitted!(_replacement);
    await tester.pump(const Duration(seconds: 31));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Şifre değişikliği doğrulanamadı.'),
      findsOneWidget,
    );
    await tap(tester, find.byTooltip('Geri'));
    changing.complete();
    await tester.pumpAndSettle();
    expect(saved, findsNothing);
    expect(fields, findsNothing);
  });

  testWidgets('password busy blocks pop, stale result cannot follow re-login', (
    tester,
  ) async {
    await show(tester);
    await fill(tester);
    final changing = auth.pending = Completer<void>();
    final submit = replacement(tester).onSubmitted!;
    submit(_replacement);
    submit(_replacement);
    await tester.pump();
    expect(auth.changes, 1);
    expect(current(tester).enabled, isFalse);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(fields, findsNWidgets(2));
    await auth.signOut();
    await tester.pumpAndSettle();
    await auth.login();
    await tester.pumpAndSettle();
    await tap(tester, row);
    changing.complete();
    await tester.pumpAndSettle();
    expect(saved, findsNothing);
    expect(current(tester).controller!.text, isEmpty);
    expect(replacement(tester).controller!.text, isEmpty);
  });

  testWidgets(
    'password keyboard and 180% text fit dark 320x640, back drops edits',
    (tester) async {
      await show(tester, small: true);
      tester.view.viewInsets = FakeViewPadding(
        bottom: 250 * tester.view.devicePixelRatio,
      );
      addTearDown(tester.view.resetViewInsets);
      await fill(tester);
      await tap(tester, find.byTooltip('Yeni şifreyi göster'));
      expect(replacement(tester).obscureText, isFalse);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(replacement(tester).obscureText, isTrue);
      await tap(tester, find.byTooltip('Geri'));
      tester.view.resetViewInsets();
      await tap(tester, row);
      expect(replacement(tester).controller!.text, isEmpty);
      await fill(tester);
      await tap(tester, save);
      expect(saved, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('password row is absent for guest, registration and recovery', (
    tester,
  ) async {
    await show(tester, guest: true);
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
    expect(auth.changes, 0);
  });
}
