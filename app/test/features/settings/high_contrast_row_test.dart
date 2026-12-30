import 'dart:async';

import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/theme/contrast_controller.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/features/settings/presentation/widgets/high_contrast_row.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _DelayedPreferences extends Fake implements SharedPreferences {
  final firstWrite = Completer<bool>();
  String cached = 'system';
  int attempts = 0;

  @override
  Object? get(String key) => cached;

  @override
  Future<bool> setString(String key, String value) {
    cached = value;
    return ++attempts == 1 ? firstWrite.future : Future.value(true);
  }

  @override
  Future<void> reload() async => cached = 'system';
}

void main() {
  const label = 'Yüksek kontrast';
  final title = find.text(label);

  Future<void> show(
    WidgetTester t,
    SharedPreferences prefs, {
    bool dark = false,
    bool system = false,
    bool enhanced = false,
  }) async {
    await t.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          theme: dark
              ? AppTheme.dark(highContrast: enhanced)
              : AppTheme.light(highContrast: enhanced),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              highContrast: system,
              textScaler: const TextScaler.linear(2.16),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: const Scaffold(
            body: SingleChildScrollView(
              child: SettingsGroup(children: [HighContrastRow()]),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  test(
    'missing and unrecognized values default to system without rewriting',
    () async {
      for (final initial in [null, 1, 'invalid']) {
        SharedPreferences.setMockInitialValues({
          'contrast_mode': ?initial,
        });
        final prefs = await SharedPreferences.getInstance();
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
        );
        addTearDown(container.dispose);
        expect(container.read(contrastModeProvider), ContrastMode.system);
        expect(prefs.get('contrast_mode'), initial);
      }
    },
  );

  for (final dark in [false, true]) {
    testWidgets(
      'one labeled switch persists across reopening at 216%, dark $dark',
      (t) async {
        SharedPreferences.setMockInitialValues({
          'text_size': 'larger',
          'theme_mode': 'dark',
        });
        final prefs = await SharedPreferences.getInstance();
        await show(t, prefs, dark: dark);
        expect(find.byType(Switch), findsOneWidget);
        expect(
          t.getSemantics(title),
          containsSemantics(
            hasToggledState: true,
            isToggled: false,
            hasTapAction: true,
          ),
        );
        await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(t, meetsGuideline(iOSTapTargetGuideline));
        await t.tap(title);
        await t.pumpAndSettle();
        expect(prefs.getString('contrast_mode'), 'enhanced');
        await t.pumpWidget(const SizedBox.shrink());
        await show(t, prefs, dark: dark);
        expect(t.getSemantics(title), containsSemantics(isToggled: true));
        await t.tap(find.byType(Switch));
        await t.pumpAndSettle();
        expect(prefs.getString('contrast_mode'), 'system');
        expect(prefs.getString('text_size'), 'larger');
        expect(prefs.getString('theme_mode'), 'dark');
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets('enhanced dark switch has a visible track and thumb', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({'contrast_mode': 'enhanced'});
    final prefs = await SharedPreferences.getInstance();
    await show(t, prefs, dark: true, enhanced: true);
    final control = t.widget<SwitchListTile>(find.byType(SwitchListTile));
    final theme = Theme.of(t.element(title));
    const active = {WidgetState.selected};
    final track =
        control.activeTrackColor ??
        theme.switchTheme.trackColor!.resolve(active)!;
    final thumb =
        control.activeThumbColor ??
        theme.switchTheme.thumbColor!.resolve(active)!;
    for (final ink in [theme.colorScheme.surface, thumb]) {
      final ratio =
          (track.computeLuminance() + .05) / (ink.computeLuminance() + .05);
      expect(ratio, greaterThanOrEqualTo(3));
    }
  });

  testWidgets(
    'system contrast takes priority and leaves the manual choice intact',
    (t) async {
      SharedPreferences.setMockInitialValues({'contrast_mode': 'enhanced'});
      final prefs = await SharedPreferences.getInstance();
      await show(t, prefs, system: true);
      expect(find.text('Açık'), findsOneWidget);
      expect(find.textContaining('Telefonun'), findsOneWidget);
      expect(find.byType(Switch), findsNothing);
      expect(t.getSemantics(title), containsSemantics(hasTapAction: false));
      expect(prefs.getString('contrast_mode'), 'enhanced');
      await show(t, prefs);
      expect(t.getSemantics(title), containsSemantics(isToggled: true));
    },
  );

  testWidgets(
    'pending saves are single-flight, failure rolls back and retry succeeds',
    (t) async {
      final prefs = _DelayedPreferences();
      await show(t, prefs);
      final change = t
          .widget<SwitchListTile>(find.byType(SwitchListTile))
          .onChanged!;
      change(true);
      change(true);
      await t.pump();
      expect(
        t.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged,
        isNull,
      );
      expect(find.text('Kaydediliyor…'), findsOneWidget);
      expect(prefs.attempts, 1);
      prefs.firstWrite.complete(false);
      await t.pumpAndSettle();
      expect(find.textContaining('kaydedilemedi'), findsOneWidget);
      expect(t.getSemantics(title), containsSemantics(isToggled: false));
      expect(prefs.cached, 'system');
      await t.tap(title);
      await t.pumpAndSettle();
      expect(find.textContaining('kaydedilemedi'), findsNothing);
      expect(prefs.cached, 'enhanced');
      expect(prefs.attempts, 2);
      expect(t.getSemantics(title), containsSemantics(isToggled: true));
    },
  );
}
