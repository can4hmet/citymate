import 'dart:async';

import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/theme/text_size_controller.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/settings/presentation/screens/preference_pages.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _DelayedPreferences extends Fake implements SharedPreferences {
  final write = Completer<bool>();
  int attempts = 0;

  @override
  Object? get(String key) => null;

  @override
  String? getString(String key) => null;

  @override
  Future<bool> setString(String key, String value) async =>
      ++attempts == 1 ? write.future : true;

  @override
  Future<void> reload() async {}
}

void main() {
  final group = find.widgetWithText(SettingsGroup, 'YAZI BOYUTU');
  Finder option(String label) =>
      find.descendant(of: group, matching: find.text(label));

  Future<void> show(
    WidgetTester t,
    SharedPreferences prefs, {
    bool dark = false,
    double deviceScale = 1,
  }) async {
    await t.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          theme: dark ? AppTheme.dark() : AppTheme.light(),
          builder: (context, child) => Consumer(
            builder: (context, ref, _) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: ref
                    .watch(textSizeProvider)
                    .apply(TextScaler.linear(deviceScale)),
                disableAnimations: true,
              ),
              child: child!,
            ),
          ),
          home: const PreferencePage(section: Preference.appearance),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> reveal(WidgetTester t, Finder target) async {
    await t.ensureVisible(target);
    await t.pumpAndSettle();
  }

  for (final dark in [false, true]) {
    testWidgets(
      'the preview inherits 216% once and choices stay accessible, dark $dark',
      (t) async {
        SharedPreferences.setMockInitialValues({'text_size': 'larger'});
        final prefs = await SharedPreferences.getInstance();
        await show(t, prefs, dark: dark, deviceScale: 1.8);
        final preview = find.text('Yakınındaki yerleri keşfet');
        await reveal(t, preview);
        final paragraph = t.renderObject<RenderParagraph>(preview);
        final size = paragraph.text.style!.fontSize!;
        expect(size, AppTextStyles.body.fontSize);
        expect(paragraph.textScaler.scale(size), closeTo(size * 2.16, .001));
        expect(find.text('+%10'), findsOneWidget);
        expect(find.text('+%20'), findsOneWidget);
        final larger = option('Daha büyük');
        await reveal(t, larger);
        expect(
          t.getSemantics(larger),
          containsSemantics(isSelected: true, hasTapAction: true),
        );
        await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(t, meetsGuideline(iOSTapTargetGuideline));
        for (final (label, saved) in [
          ('Sistem', 'system'),
          ('Büyük', 'large'),
          ('Daha büyük', 'larger'),
        ]) {
          final target = option(label);
          await reveal(t, target);
          await t.tap(target);
          await t.pumpAndSettle();
          expect(target.hitTestable(), findsOneWidget);
          expect(t.getSemantics(target), containsSemantics(isSelected: true));
          expect(prefs.getString('text_size'), saved);
        }
        expect(prefs.getString('theme_mode'), isNull);
        expect(prefs.getString('map_view'), isNull);
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'a failed save keeps the prior size, ignores duplicate taps and allows retry',
    (t) async {
      final prefs = _DelayedPreferences();
      await show(t, prefs);
      final large = option('Büyük');
      await reveal(t, large);
      await t.tap(large);
      await t.tap(large);
      await t.pump();
      expect(prefs.attempts, 1);
      expect(find.text('Kaydediliyor…'), findsOneWidget);
      expect(find.textContaining('Yazı boyutu kaydedilemedi'), findsNothing);
      prefs.write.complete(false);
      await t.pumpAndSettle();
      expect(find.textContaining('Yazı boyutu kaydedilemedi'), findsOneWidget);
      expect(
        t.getSemantics(option('Sistem')),
        containsSemantics(isSelected: true),
      );
      await t.tap(large);
      await t.pumpAndSettle();
      expect(prefs.attempts, 2);
      expect(t.getSemantics(large), containsSemantics(isSelected: true));
      expect(find.textContaining('Yazı boyutu kaydedilemedi'), findsNothing);
    },
  );
}
