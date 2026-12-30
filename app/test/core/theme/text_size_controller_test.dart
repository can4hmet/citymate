import 'dart:async';

import 'package:citymate/app.dart';
import 'package:citymate/core/auth/app_lock_gate.dart';
import 'package:citymate/core/routing/app_router.dart';
import 'package:citymate/core/theme/text_size_controller.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _DeviceScaler extends TextScaler {
  const _DeviceScaler();
  @override
  double get textScaleFactor => 1.8;

  @override
  double scale(double fontSize) => fontSize * (fontSize > 20 ? 1.25 : 1.8);
}

class _PendingWrite extends Fake implements SharedPreferences {
  final write = Completer<bool>();
  int writes = 0;
  int reloads = 0;

  @override
  Object? get(String key) => 'large';

  @override
  Future<bool> setString(String key, String value) {
    writes++;
    return write.future;
  }

  @override
  Future<void> reload() async {
    reloads++;
  }
}

ProviderContainer _open(SharedPreferences prefs) => ProviderContainer(
  overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
);

void main() {
  test('honours the device curve for each font and does not double scale', () {
    const platform = _DeviceScaler();
    expect(AppTextSize.system.apply(platform), same(platform));
    final large = AppTextSize.large.apply(platform);
    expect(large, AppTextSize.large.apply(platform));
    expect(large.hashCode, AppTextSize.large.apply(platform).hashCode);
    expect(large.scale(14), closeTo(14 * 1.8 * 1.1, .001));
    expect(large.scale(32), closeTo(32 * 1.25 * 1.1, .001));
    expect(
      AppTextSize.larger.apply(platform).scale(14),
      closeTo(14 * 2.16, .001),
    );
    expect(AppTextSize.larger.apply(platform), isNot(large));
  });

  test(
    'invalid records follow the device, size and theme restore separately',
    () async {
      for (final invalid in [null, false, 'unknown']) {
        SharedPreferences.setMockInitialValues({
          'text_size': ?invalid,
          'theme_mode': 'dark',
          'map_view': 'satellite',
        });
        final prefs = await SharedPreferences.getInstance();
        final app = _open(prefs);
        expect(app.read(textSizeProvider), AppTextSize.system);
        expect(
          await app.read(textSizeProvider.notifier).save(AppTextSize.larger),
          isTrue,
        );
        app.dispose();
        await prefs.reload();
        final fresh = _open(prefs);
        expect(fresh.read(textSizeProvider), AppTextSize.larger);
        expect(
          await fresh.read(textSizeProvider.notifier).save(AppTextSize.system),
          isTrue,
        );
        expect(prefs.get('text_size'), 'system');
        expect(prefs.get('theme_mode'), 'dark');
        expect(prefs.get('map_view'), 'satellite');
        fresh.dispose();
      }
    },
  );

  test(
    'an unconfirmed or failed save never replaces the last confirmed choice',
    () async {
      for (final throws in [false, true]) {
        final prefs = _PendingWrite();
        final app = _open(prefs);
        final controller = app.read(textSizeProvider.notifier);
        expect(await controller.save(AppTextSize.large), isTrue);
        final saving = controller.save(AppTextSize.larger);
        expect(await controller.save(AppTextSize.system), isFalse);
        expect(app.read(textSizeProvider), AppTextSize.large);
        if (throws) {
          prefs.write.completeError(StateError('Storage unavailable'));
        } else {
          prefs.write.complete(false);
        }
        expect(await saving, isFalse);
        expect(prefs.writes, 1);
        expect(prefs.reloads, 1);
        expect(app.read(textSizeProvider), AppTextSize.large);
        app.dispose();
      }
    },
  );

  testWidgets(
    'scales the gate, routes and overlays in place while following the OS',
    (t) async {
      SharedPreferences.setMockInitialValues({'text_size': 'large'});
      final prefs = await SharedPreferences.getInstance();
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: Text('Ana sayfa')),
          ),
          GoRoute(
            path: '/edit',
            builder: (_, _) => const Scaffold(body: TextField()),
          ),
        ],
      );
      addTearDown(router.dispose);
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appRouterProvider.overrideWithValue(router),
        ],
      );
      addTearDown(container.dispose);
      t.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const CityMateApp(),
        ),
      );
      await t.pumpAndSettle();
      double scaled(Finder target) =>
          MediaQuery.textScalerOf(t.element(target)).scale(16);
      expect(scaled(find.byType(AppLockGate)), closeTo(26.4, .001));
      expect(scaled(find.text('Ana sayfa')), closeTo(26.4, .001));
      router.go('/edit');
      await t.pumpAndSettle();
      final field = find.byType(TextField);
      await t.enterText(field, 'Çiğ köfte');
      final editor = t.state(field);
      final lock = t.state(find.byType(AppLockGate));
      final sizes = container.read(textSizeProvider.notifier);
      await sizes.save(AppTextSize.larger);
      await t.pumpAndSettle();
      expect(t.state(field), same(editor));
      expect(t.state(find.byType(AppLockGate)), same(lock));
      expect(find.text('Çiğ köfte'), findsOneWidget);
      expect(scaled(field), closeTo(28.8, .001));
      t.platformDispatcher.textScaleFactorTestValue = 1.8;
      await t.pumpAndSettle();
      expect(scaled(field), closeTo(34.56, .001));
      final dialog = showDialog<void>(
        context: t.element(field),
        builder: (_) => const AlertDialog(content: Text('İşlem')),
      );
      await t.pumpAndSettle();
      expect(scaled(find.text('İşlem')), closeTo(34.56, .001));
      await sizes.save(AppTextSize.system);
      await t.pumpAndSettle();
      expect(scaled(find.text('İşlem')), closeTo(28.8, .001));
      Navigator.of(t.element(find.text('İşlem'))).pop();
      await t.pumpAndSettle();
      await dialog;
      expect(find.text('Çiğ köfte'), findsOneWidget);
    },
  );
}
