import 'package:citymate/core/theme/app_color_scheme.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppColorScheme.dark', () {
    final scheme = AppColorScheme.dark();

    test('maps every role to the spec dark-mode hex value', () {
      expect(scheme.voidColor, AppColors.darkVoid);
      expect(scheme.background, AppColors.darkBackground);
      expect(scheme.surface, AppColors.darkSurface);
      expect(scheme.elevatedSurface, AppColors.darkElevatedSurface);
      expect(scheme.hairline, AppColors.darkHairline);
      expect(scheme.border, AppColors.darkBorder);
      expect(scheme.textPrimary, AppColors.darkTextPrimary);
      expect(scheme.textSecondary, AppColors.darkTextSecondary);
      expect(scheme.textTertiary, AppColors.darkTextTertiary);
      expect(scheme.brandPrimary, AppColors.brandPrimary);
      expect(scheme.accent, AppColors.accent);
      expect(scheme.accentStrong, AppColors.accent);
      expect(scheme.premiumGold, AppColors.premiumGold);
    });

    test('void is darker than background, which is darker than surface', () {
      expect(
        scheme.voidColor.computeLuminance(),
        lessThan(scheme.background.computeLuminance()),
      );
      expect(
        scheme.background.computeLuminance(),
        lessThan(scheme.surface.computeLuminance()),
      );
      expect(
        scheme.surface.computeLuminance(),
        lessThan(scheme.elevatedSurface.computeLuminance()),
      );
    });

    test('hairline is quieter than border', () {
      expect(
        scheme.hairline.computeLuminance(),
        lessThan(scheme.border.computeLuminance()),
      );
    });
  });

  group('AppColorScheme.light', () {
    final scheme = AppColorScheme.light();

    test('maps every role to the spec light-mode hex value', () {
      expect(scheme.voidColor, AppColors.lightVoid);
      expect(scheme.background, AppColors.lightBackground);
      expect(scheme.surface, AppColors.lightSurface);
      expect(scheme.elevatedSurface, AppColors.lightElevatedSurface);
      expect(scheme.hairline, AppColors.lightHairline);
      expect(scheme.border, AppColors.lightBorder);
      expect(scheme.textPrimary, AppColors.lightTextPrimary);
      expect(scheme.textSecondary, AppColors.lightTextSecondary);
      expect(scheme.textTertiary, AppColors.lightTextTertiary);
      expect(scheme.brandPrimary, AppColors.brandPrimary);
      expect(scheme.accent, AppColors.accent);
      expect(scheme.accentStrong, AppColors.accentStrongLight);
      expect(scheme.premiumGold, AppColors.premiumGold);
    });

    test('surface is lighter than background, which is lighter than void', () {
      expect(
        scheme.voidColor.computeLuminance(),
        lessThan(scheme.background.computeLuminance()),
      );
      expect(
        scheme.background.computeLuminance(),
        lessThan(scheme.surface.computeLuminance()),
      );
    });

    test('accentStrong is legible as ink on the light background', () {
      final contrast =
          (scheme.background.computeLuminance() + 0.05) /
          (scheme.accentStrong.computeLuminance() + 0.05);
      expect(contrast, greaterThanOrEqualTo(4.5));
    });

    test('the plain accent is NOT legible as ink — hence accentStrong', () {
      final contrast =
          (scheme.background.computeLuminance() + 0.05) /
          (scheme.accent.computeLuminance() + 0.05);
      expect(contrast, lessThan(3));
    });

    test('border is visible against surface, not near-invisible', () {
      // The spec's #E3E8E4 sits at ~1.1:1 on white, which reads as an
      // unfinished edge rather than a deliberate one.
      final contrast =
          (scheme.surface.computeLuminance() + 0.05) /
          (scheme.border.computeLuminance() + 0.05);
      expect(contrast, greaterThan(1.3));
    });
  });

  test('copyWith overrides only the given fields', () {
    final base = AppColorScheme.dark();
    final copy = base.copyWith(background: AppColors.lightBackground);

    expect(copy.background, AppColors.lightBackground);
    expect(copy.surface, base.surface);
    expect(copy.textPrimary, base.textPrimary);
  });

  test('lerp at t=0 and t=1 returns the boundary schemes', () {
    final dark = AppColorScheme.dark();
    final light = AppColorScheme.light();

    final atStart = dark.lerp(light, 0);
    final atEnd = dark.lerp(light, 1);

    expect(atStart.background, dark.background);
    expect(atEnd.background, light.background);
  });
}
