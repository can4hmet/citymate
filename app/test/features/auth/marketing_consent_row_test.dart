import 'dart:async';

import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/data/fake_auth_repository.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/presentation/widgets/marketing_consent_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _DelayedConsent extends FakeAuthRepository {
  final decisions = <bool>[];
  final writes = <Completer<void>>[];

  @override
  Future<void> setMarketingConsent({
    required bool granted,
    required String documentVersion,
  }) {
    decisions.add(granted);
    writes.add(Completer<void>());
    return writes.last.future;
  }
}

void main() {
  Future<_DelayedConsent> showRow(
    WidgetTester tester, {
    bool highContrast = false,
  }) async {
    final auth = _DelayedConsent();
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(auth)],
        child: MaterialApp(
          theme: highContrast
              ? AppTheme.dark(highContrast: true)
              : AppTheme.light(),
          home: const Scaffold(body: MarketingConsentRow()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return auth;
  }

  Future<void> toggle(WidgetTester tester) async {
    await tester.tap(find.byType(Switch));
    await tester.pump();
  }

  testWidgets('marketing switch follows the high contrast theme', (
    tester,
  ) async {
    await showRow(tester, highContrast: true);
    final finder = find.byType(Switch);
    final control = tester.widget<Switch>(finder);
    final theme = SwitchTheme.of(tester.element(finder));
    expect(control.activeThumbColor, isNull);
    expect(control.activeTrackColor, isNull);
    expect(control.inactiveThumbColor, isNull);
    expect(control.inactiveTrackColor, isNull);
    expect(control.trackOutlineColor, isNull);
    for (final states in [
      <WidgetState>{},
      {WidgetState.selected},
    ]) {
      final thumb = theme.thumbColor!.resolve(states)!.computeLuminance() + .05;
      final track = theme.trackColor!.resolve(states)!.computeLuminance() + .05;
      expect(
        thumb > track ? thumb / track : track / thumb,
        greaterThanOrEqualTo(3),
      );
    }
  });

  testWidgets('an earlier failure cannot undo a newer choice', (tester) async {
    final auth = await showRow(tester);
    await toggle(tester);
    await toggle(tester);
    await toggle(tester);
    expect(auth.decisions, [true, false, true]);
    auth.writes.first.completeError(const AuthFailure.network());
    await tester.pump();
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    expect(find.byType(SnackBar), findsNothing);
    auth.writes[1].complete();
    auth.writes.last.complete();
    await tester.pumpAndSettle();
  });

  for (final grantSucceeds in [true, false]) {
    testWidgets('a failed withdrawal restores the last saved decision '
        '(grant succeeded: $grantSucceeds)', (tester) async {
      final auth = await showRow(tester);
      await toggle(tester);
      await toggle(tester);
      expect(auth.decisions, [true, false]);
      if (grantSucceeds) {
        auth.writes.first.complete();
      } else {
        auth.writes.first.completeError(const AuthFailure.network());
      }
      await tester.pump();
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
      auth.writes.last.completeError(const AuthFailure.network());
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(find.byType(Switch)).value, grantSucceeds);
      expect(find.byType(SnackBar), findsOneWidget);
    });
  }

  testWidgets('assistive taps can withdraw a pending grant', (tester) async {
    final auth = await showRow(tester);
    final row = find.semantics.byLabel('Kampanya ve duyuru bildirimleri');
    tester.semantics.tap(row);
    await tester.pump();
    tester.semantics.tap(row);
    await tester.pump();
    expect(auth.decisions, [true, false]);
    for (final write in auth.writes) {
      write.complete();
    }
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
  });
}
