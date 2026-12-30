import 'dart:async';

import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/design_system/components/controls/pulse_button.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/settings/data/account_export.dart';
import 'package:citymate/features/settings/presentation/screens/account_export_page.dart';
import 'package:citymate/features/settings/presentation/screens/preference_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _user = AppUser(
  id: 'same',
  displayName: 'Ada',
  accountType: AccountType.user,
  isEmailConfirmed: true,
);

AuthState _login(Object key) => AuthState.authenticated(
  _user,
  sessionKey: key,
  registration: RegistrationStatus.accepted,
);

class _Auth extends AuthController {
  @override
  AuthState build() => _login(Object());

  AuthState get current => state;
  set current(AuthState next) => state = next;
}

class _Exporter implements AccountExporter {
  final sessions = <AuthState>[];
  late bool Function() active;
  Completer<ExportResult>? pending;
  ExportResult next = ExportResult.saved;

  @override
  Future<ExportResult> save(AuthState session, bool Function() active) async {
    sessions.add(session);
    this.active = active;
    return pending?.future ?? next;
  }
}

void main() {
  late _Auth auth;
  late _Exporter exporter;
  final button = find.byType(PulseButton);
  final save = find.text('Dosyayı kaydet');
  final saved = find.text('Dosyan kaydedildi.');
  final retry = find.text('Tekrar dene');

  Future<void> show(
    WidgetTester tester, {
    bool privacy = false,
    bool small = false,
  }) async {
    auth = _Auth();
    exporter = _Exporter();
    if (small) {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
    }
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(() => auth),
          accountExporterProvider.overrideWithValue(exporter),
        ],
        child: MaterialApp(
          theme: small
              ? AppTheme.dark().copyWith(platform: TargetPlatform.iOS)
              : AppTheme.light().copyWith(platform: TargetPlatform.android),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(small ? 1.8 : 1),
              disableAnimations: small,
            ),
            child: child!,
          ),
          home: privacy
              ? const PreferencePage(section: Preference.privacy)
              : const AccountExportPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('privacy keeps KVKK contact and opens one explicit file action', (
    tester,
  ) async {
    await show(tester, privacy: true);
    expect(find.text('destek@citymate.app'), findsOneWidget);
    expect(find.text('Verilerimi talep et'), findsNothing);
    await tap(tester, find.text('Verilerimi indir'));
    expect(find.byType(AccountExportPage), findsOneWidget);
    expect(find.text('DOSYADA NELER VAR?'), findsOneWidget);
    expect(find.textContaining('JSON'), findsOneWidget);
    expect(find.textContaining('Dosya adını'), findsOneWidget);
    expect(button, findsOneWidget);
    expect(exporter.sessions, isEmpty);
    await tap(tester, save);
    expect(exporter.sessions.single, same(auth.current));
    expect(saved, findsOneWidget);
    expect(
      find.ancestor(
        of: saved,
        matching: find.byWidgetPredicate(
          (w) => w is Semantics && (w.properties.liveRegion ?? false),
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('pending export ignores duplicate taps, cancellation is quiet', (
    tester,
  ) async {
    await show(tester);
    exporter.pending = Completer<ExportResult>();
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.tap(button);
    await tester.pump();
    expect(tester.widget<PulseButton>(button).isLoading, isTrue);
    expect(exporter.sessions, hasLength(1));
    expect(exporter.active(), isTrue);
    exporter.pending!.complete(ExportResult.cancelled);
    await tester.pumpAndSettle();
    expect(save, findsOneWidget);
    expect(saved, findsNothing);
    expect(retry, findsNothing);
  });

  testWidgets('failure and busy can retry on a narrow dark iOS screen', (
    tester,
  ) async {
    await show(tester, small: true);
    expect(find.textContaining('klasör'), findsOneWidget);
    exporter.next = ExportResult.failed;
    await tap(tester, save);
    expect(find.textContaining('kaydedilemedi'), findsOneWidget);
    exporter.next = ExportResult.busy;
    await tap(tester, retry);
    expect(saved, findsNothing);
    exporter.next = ExportResult.saved;
    await tap(tester, retry);
    expect(saved, findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  });

  testWidgets('signing in again invalidates pending results and old notices', (
    tester,
  ) async {
    await show(tester);
    exporter.pending = Completer<ExportResult>();
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    final next = _login(Object());
    auth.current = next;
    expect(exporter.active(), isFalse);
    await tester.pump();
    exporter.pending!.complete(ExportResult.saved);
    await tester.pumpAndSettle();
    expect(saved, findsNothing);
    await tap(tester, save);
    expect(exporter.sessions.last.sessionKey, same(next.sessionKey));
    expect(saved, findsOneWidget);
    auth.current = _login(Object());
    await tester.pumpAndSettle();
    expect(saved, findsNothing);
  });

  testWidgets('leaving before save invalidates the destination', (
    tester,
  ) async {
    await show(tester, privacy: true);
    await tap(tester, find.text('Verilerimi indir'));
    exporter.pending = Completer<ExportResult>();
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    await tester.tap(find.byTooltip('Geri'));
    await tester.pump();
    expect(exporter.active(), isFalse);
    await tester.pumpAndSettle();
    expect(exporter.active(), isFalse);
    exporter.pending!.complete(ExportResult.saved);
    await tester.pumpAndSettle();
    expect(saved, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('guest, recovery, pending registration and MFA cannot export', (
    tester,
  ) async {
    await show(tester);
    final stale = tester.widget<PulseButton>(button).onPressed!;
    for (final restricted in const [
      AuthState.authenticated(
        _user,
        requiresPasswordReset: true,
        registration: RegistrationStatus.accepted,
      ),
      AuthState.authenticated(_user),
      AuthState.authenticated(
        _user,
        requiresSecondFactor: true,
        registration: RegistrationStatus.accepted,
      ),
      AuthState.guest(),
    ]) {
      auth.current = restricted;
      stale();
      await tester.pumpAndSettle();
      expect(button, findsNothing);
    }
    expect(find.text('Giriş yapın'), findsOneWidget);
    expect(exporter.sessions, isEmpty);
  });
}
