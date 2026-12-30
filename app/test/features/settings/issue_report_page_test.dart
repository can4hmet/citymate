import 'dart:async';

import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/design_system/components/controls/pulse_button.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/settings/data/issue_report.dart';
import 'package:citymate/features/settings/presentation/screens/preference_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Auth extends AuthController {
  @override
  AuthState build() => const AuthState.guest();

  void signIn() => state = AuthState.authenticated(
    const AppUser(
      id: 'same',
      displayName: 'Ada',
      accountType: AccountType.user,
      isEmailConfirmed: true,
    ),
    sessionKey: UniqueKey(),
    registration: RegistrationStatus.accepted,
  );
}

const _receipt = 'CM-0123456789AB';
const _message = 'Haritayı açınca\nkaydettiğim yerler görünmüyor.';

class _Reporter implements IssueReporter {
  final sessions = <AuthState>[];
  final reports = <IssueReport>[];
  Completer<String>? pending;
  ReportFailure? failure;

  @override
  Future<String> submit(AuthState session, IssueReport report) async {
    sessions.add(session);
    reports.add(report);
    if (failure case final problem?) throw problem;
    return pending?.future ?? _receipt;
  }
}

void main() {
  late _Auth auth;
  late _Reporter reporter;
  final field = find.byType(TextField);
  final submit = find.byType(PulseButton);
  final success = find.text('Bildirimin alındı');

  Future<void> tap(WidgetTester t, Finder finder) async {
    await t.ensureVisible(finder);
    await t.pumpAndSettle();
    await t.tap(finder);
    await t.pumpAndSettle();
  }

  Future<void> open(WidgetTester t, {bool small = false}) async {
    auth = _Auth();
    reporter = _Reporter();
    await t.binding.setSurfaceSize(
      small ? const Size(320, 640) : const Size(390, 844),
    );
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(() => auth),
          issueReporterProvider.overrideWithValue(reporter),
        ],
        child: MaterialApp(
          theme: small ? AppTheme.dark(highContrast: true) : AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(small ? 2.16 : 1),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: const PreferencePage(section: Preference.support),
        ),
      ),
    );
    await t.pumpAndSettle();
    await tap(t, find.text('Hata veya sorun bildir'));
    expect(find.text('Sorun bildir'), findsOneWidget);
  }

  testWidgets(
    'guest validates, chooses a topic, copies the receipt and exits',
    (t) async {
      await open(t);
      expect(find.textContaining('Misafir'), findsOneWidget);
      await t.enterText(field, 'Kısa');
      await tap(t, submit);
      expect(find.text(IssueReport.validate('Kısa')!), findsOneWidget);
      expect(reporter.reports, isEmpty);
      await tap(t, find.text('Konu'));
      await tap(t, find.text(IssueTopic.map.label));
      await t.enterText(field, _message);
      await tap(t, submit);
      expect(reporter.sessions.single, isA<AuthGuest>());
      expect(reporter.reports.single.topic, IssueTopic.map);
      expect(reporter.reports.single.description, _message);
      expect(success, findsOneWidget);
      expect(field, findsNothing);
      String? copied;
      final messenger = t.binding.defaultBinaryMessenger
        ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await tap(t, find.text(_receipt));
      expect(copied, _receipt);
      expect(find.textContaining('kopyalandı'), findsOneWidget);
      await tap(t, submit);
      expect(find.text('Yardım ve destek'), findsOneWidget);
    },
  );

  testWidgets(
    'offline, rate limit and edits preserve only the intended retry',
    (t) async {
      await open(t);
      reporter.failure = ReportFailure.offline;
      await t.enterText(field, _message);
      await tap(t, submit);
      expect(find.text(_message), findsOneWidget);
      expect(find.text('Tekrar dene'), findsOneWidget);
      await t.enterText(field, '  $_message ');
      reporter.failure = ReportFailure.limited;
      await tap(t, submit);
      expect(find.textContaining('sınırına'), findsOneWidget);
      final id = reporter.reports.first.requestId;
      expect(reporter.reports.last.requestId, id);
      await t.enterText(field, '$_message Yeni bilgi');
      await t.pump();
      expect(find.textContaining('sınırına'), findsNothing);
      reporter.failure = null;
      await tap(t, submit);
      expect(reporter.reports.last.requestId, isNot(id));
      expect(success, findsOneWidget);
    },
  );

  testWidgets(
    'single flight, same user new session clears text and late reply',
    (t) async {
      await open(t);
      auth.signIn();
      await t.pumpAndSettle();
      expect(find.textContaining('hesabına'), findsOneWidget);
      reporter.pending = Completer<String>();
      await t.enterText(field, _message);
      final send = t.widget<PulseButton>(submit).onPressed!;
      send();
      send();
      await t.pump();
      expect(reporter.sessions.single, isA<AuthAuthenticated>());
      expect(t.widget<PulseButton>(submit).isLoading, isTrue);
      expect(t.widget<TextField>(field).enabled, isFalse);
      auth.signIn();
      await t.pumpAndSettle();
      reporter.pending!.complete(_receipt);
      await t.pumpAndSettle();
      expect(success, findsNothing);
      expect(find.text(_message), findsNothing);
      expect(find.text(_receipt), findsNothing);
    },
  );

  testWidgets('rejects very large pastes without overwriting the draft', (
    t,
  ) async {
    await open(t);
    await t.enterText(field, _message);
    await t.enterText(field, 'a' * 50000);
    await t.pump();
    expect(find.textContaining('eklenmedi'), findsOneWidget);
    expect(find.text(_message), findsOneWidget);
    expect(reporter.reports, isEmpty);
    await t.enterText(field, '🍊' * IssueReport.maxLength);
    await t.pump();
    expect(find.text('2000 / 2000'), findsOneWidget);
    expect(find.textContaining('eklenmedi'), findsNothing);
  });

  testWidgets('a confirmed request conflict permits a fresh attempt', (
    t,
  ) async {
    await open(t);
    reporter.failure = ReportFailure.conflict;
    await t.enterText(field, _message);
    await tap(t, submit);
    reporter.failure = null;
    await tap(t, submit);
    expect(
      reporter.reports.first.requestId,
      isNot(reporter.reports.last.requestId),
    );
    expect(success, findsOneWidget);
  });

  testWidgets('back can keep or discard an unsent draft', (t) async {
    await open(t);
    await t.enterText(field, _message);
    await t.pump();
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await tap(t, find.text('Yazmaya devam et'));
    expect(find.text(_message), findsOneWidget);
    await tap(t, find.byTooltip('Geri'));
    await tap(t, find.text('Taslağı sil'));
    expect(find.text('Yardım ve destek'), findsOneWidget);
    expect(reporter.reports, isEmpty);
  });

  testWidgets('320px at 216%, keyboard, high contrast, topic and receipt', (
    t,
  ) async {
    await open(t, small: true);
    await tap(t, find.text('Konu'));
    await tap(t, find.text(IssueTopic.payment.label));
    await t.enterText(field, _message);
    t.view.viewInsets = FakeViewPadding(bottom: 180 * t.view.devicePixelRatio);
    addTearDown(t.view.resetViewInsets);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await tap(t, submit);
    t.view.resetViewInsets();
    await t.pumpAndSettle();
    expect(success, findsOneWidget);
    expect(reporter.reports.single.topic, IssueTopic.payment);
    expect(t.takeException(), isNull);
  });
}
