import 'package:citymate/core/theme/app_color_scheme.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppColorScheme.dark', () {
    final scheme = AppColorScheme.dark();

    test('maps every role to the spec dark-mode hex value', () {
      expect(scheme.background, AppColors.darkBackground);
      expect(scheme.surface, AppColors.darkSurface);
      expect(scheme.elevatedSurface, AppColors.darkElevatedSurface);
      expect(scheme.border, AppColors.darkBorder);
      expect(scheme.textPrimary, AppColors.darkTextPrimary);
      expect(scheme.textSecondary, AppColors.darkTextSecondary);
      expect(scheme.brandPrimary, AppColors.brandPrimary);
      expect(scheme.accent, AppColors.accent);
      expect(scheme.premiumGold, AppColors.premiumGold);
    });
  });

  group('AppColorScheme.light', () {
    final scheme = AppColorScheme.light();

    test('maps every role to the spec light-mode hex value', () {
      expect(scheme.background, AppColors.lightBackground);
      expect(scheme.surface, AppColors.lightSurface);
      expect(scheme.border, AppColors.lightBorder);
      expect(scheme.textPrimary, AppColors.lightTextPrimary);
      expect(scheme.textSecondary, AppColors.lightTextSecondary);
      expect(scheme.brandPrimary, AppColors.brandPrimary);
      expect(scheme.accent, AppColors.accent);
      expect(scheme.premiumGold, AppColors.premiumGold);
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
