import 'package:citymate/core/theme/app_color_scheme.dart';
import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/design_system/components/backdrop/auth_backdrop.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_gradients.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Positive direction is intentional. Dark theme ink must stay lighter than its ground.
double _contrast(Color ink, Color ground) =>
    (ink.computeLuminance() + .05) / (ground.computeLuminance() + .05);

void main() {
  final dark = AppColorScheme.dark();

  test('blue-grey cards stay distinct from the lifted page background', () {
    expect(dark.background.computeLuminance(), greaterThan(.018));
    expect(_contrast(dark.surface, dark.background), greaterThan(1.2));
    expect(_contrast(dark.surfaceMuted, dark.surface), greaterThan(1.2));
    expect(
      dark.hairline.computeLuminance(),
      greaterThan(dark.surfaceMuted.computeLuminance()),
    );
    for (final surface in [dark.background, dark.surface, dark.surfaceMuted]) {
      expect(surface.b, greaterThan(surface.g));
      expect(surface.g, greaterThan(surface.r));
    }
  });

  test('text, status colours and control outlines clear the dark surfaces', () {
    for (final surface in [
      dark.voidColor,
      dark.background,
      dark.surface,
      dark.surfaceMuted,
    ]) {
      for (final ink in [
        dark.textPrimary,
        dark.textSecondary,
        dark.textTertiary,
        dark.accent,
        dark.success,
        dark.error,
        dark.premiumGold,
      ]) {
        expect(
          _contrast(ink, surface),
          greaterThanOrEqualTo(4.5),
          reason: 'Text $ink on $surface',
        );
      }
      expect(_contrast(dark.border, surface), greaterThanOrEqualTo(3));
    }
  });

  test('button colours remain independent of the dark ground', () {
    const shade = Color(0xFF030711);
    expect(AppGradients.primaryButton.colors, [
      Color.lerp(const Color(0xFF54ACF4), shade, .35),
      Color.lerp(const Color(0xFF1C7DEE), shade, .21),
      const Color(0xFF2043CD),
    ]);
  });

  for (final isDark in [false, true]) {
    testWidgets('auth backdrop keeps its intended ground, dark $isDark', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: isDark ? AppTheme.dark() : AppTheme.light(),
          home: const AuthBackdrop(child: SizedBox.expand()),
        ),
      );
      final box = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(AuthBackdrop),
          matching: find.byType(DecoratedBox),
        ),
      );
      final decoration = box.decoration as BoxDecoration;
      final glow = decoration.gradient! as RadialGradient;
      if (!isDark) {
        expect(decoration.color, AppColors.lightVoid);
        expect(glow.colors, [
          AppColors.gradientMid.withValues(alpha: .16),
          AppColors.lightVoid.withValues(alpha: 0),
        ]);
        return;
      }
      final top = glow.colors.first;
      expect(top.a, 1);
      expect(glow.colors.last, dark.background);
      expect(top.b, greaterThan(dark.background.b));
      // Brightest translucent corner of AuroraCard over the strongest glow.
      final glass = Color.alphaBlend(
        Color.lerp(dark.surface, Colors.white, .12)!.withValues(alpha: .72),
        top,
      );
      expect(_contrast(dark.textTertiary, glass), greaterThanOrEqualTo(4.5));
      expect(_contrast(dark.border, glass), greaterThanOrEqualTo(3));
    });

    testWidgets('settings keep solid cards and readable cues, dark $isDark', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: isDark ? AppTheme.dark() : AppTheme.light(),
          home: const Scaffold(
            body: Column(
              children: [
                SettingsHeader(title: 'Ayarlar'),
                SettingsGroup(
                  title: 'Tema',
                  children: [
                    SettingsRow(label: 'Sistem', selected: true),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      final surface = isDark ? dark.surface : AppColors.lightSurface;
      final card = tester.widget<Material>(
        find.descendant(
          of: find.byType(SettingsGroup),
          matching: find.byType(Material),
        ),
      );
      expect(card.color, surface);
      final label = tester.widget<Text>(find.text('TEMA')).style!.color!;
      final check = tester
          .widget<Icon>(find.byIcon(AppIcons.fieldValid))
          .color!;
      final back = tester
          .widget<IconButton>(find.byType(IconButton))
          .style!
          .foregroundColor!
          .resolve({})!;
      if (isDark) {
        expect(_contrast(label, dark.background), greaterThanOrEqualTo(4.5));
        expect(_contrast(back, surface), greaterThanOrEqualTo(3));
        expect(_contrast(check, surface), greaterThanOrEqualTo(3));
        expect(label, back);
        expect(label, AppColors.darkAccent);
        expect(check, label);
      } else {
        expect(label, AppColors.gradientBottom);
        expect(back, AppColors.gradientBottom);
        expect(check, AppColors.brand);
      }
    });
  }
}
