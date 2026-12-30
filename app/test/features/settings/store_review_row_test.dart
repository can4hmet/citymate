import 'dart:async';

import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/features/settings/data/store_review.dart';
import 'package:citymate/features/settings/presentation/screens/preference_pages.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Store implements StoreReview {
  _Store(this.storeName);
  @override
  final String storeName;
  int calls = 0;
  Completer<bool>? pending;

  @override
  Future<bool> open({bool Function()? allowFallback}) {
    calls++;
    return pending?.future ?? Future.value(true);
  }
}

void main() {
  final label = find.text('Uygulamayı değerlendir');
  final failure = find.textContaining('açılamadı');
  final row = find.ancestor(of: label, matching: find.byType(SettingsRow));

  Future<ProviderContainer> show(
    WidgetTester t,
    StoreReview? store, {
    bool small = false,
  }) async {
    await t.binding.setSurfaceSize(
      small ? const Size(320, 640) : const Size(390, 844),
    );
    addTearDown(() => t.binding.setSurfaceSize(null));
    final container = ProviderContainer(
      overrides: [storeReviewProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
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
    expect(label, findsOneWidget);
    expect(find.text('Hata veya sorun bildir'), findsOneWidget);
    await t.ensureVisible(row);
    await t.pumpAndSettle();
    return container;
  }

  testWidgets(
    'unverified store explains availability and does not ask for stars',
    (t) async {
      await show(t, null);
      expect(find.text('YAKINDA'), findsOneWidget);
      await t.tap(label);
      await t.pumpAndSettle();
      expect(find.textContaining('doğrulan'), findsOneWidget);
      expect(find.text('Anladım'), findsOneWidget);
    },
  );

  for (final small in [false, true]) {
    testWidgets('one handoff, cancellation and explicit retry, small $small', (
      t,
    ) async {
      final store = _Store(small ? 'App Store' : 'Google Play')
        ..pending = Completer<bool>();
      await show(t, store, small: small);
      expect(find.text('YAKINDA'), findsNothing);
      expect(find.text(store.storeName), findsOneWidget);
      expect(t.getSize(row).height, greaterThanOrEqualTo(44));
      expect(
        t.getSemantics(label),
        containsSemantics(hasTapAction: true, isButton: true),
      );
      final tap = t.widget<SettingsRow>(row).onTap!;
      tap();
      tap();
      await t.pump();
      expect(store.calls, 1);
      expect(t.widget<SettingsRow>(row).onTap, isNull);
      expect(find.textContaining('açılıyor'), findsOneWidget);
      store.pending!.complete(false);
      await t.pumpAndSettle();
      expect(failure, findsOneWidget);
      expect(find.textContaining('bağlantı'), findsOneWidget);
      store.pending = null;
      await t.ensureVisible(label);
      await t.pumpAndSettle();
      await t.tap(label);
      await t.pumpAndSettle();
      expect(failure, findsNothing);
      expect(find.text(store.storeName), findsOneWidget);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpAndSettle();
      expect(store.calls, 2);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(BottomSheet), findsNothing);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets(
    'stale platform errors do not cross provider changes or disposal',
    (t) async {
      final original = _Store('Google Play')..pending = Completer<bool>();
      final container = await show(t, original);
      await t.tap(label);
      await t.pump();
      final replacement = _Store('App Store')..pending = Completer<bool>();
      container.updateOverrides([
        storeReviewProvider.overrideWithValue(replacement),
      ]);
      await t.pumpAndSettle();
      original.pending!.completeError(StateError('platform'));
      await t.pumpAndSettle();
      expect(find.text('App Store'), findsOneWidget);
      expect(failure, findsNothing);
      await t.tap(label);
      await t.pump();
      expect(replacement.calls, 1);
      await t.pumpWidget(const SizedBox.shrink());
      replacement.pending!.complete(false);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    },
  );
}
