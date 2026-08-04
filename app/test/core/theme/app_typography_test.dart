import 'package:citymate/core/theme/app_typography.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('standard() maps every role to the matching AppTextStyles token', () {
    final typography = AppTypography.standard();

    expect(typography.display, AppTextStyles.display);
    expect(typography.displayLarge, AppTextStyles.displayLarge);
    expect(typography.heading, AppTextStyles.heading);
    expect(typography.headingLarge, AppTextStyles.headingLarge);
    expect(typography.bodySmall, AppTextStyles.bodySmall);
    expect(typography.body, AppTextStyles.body);
    expect(typography.bodyLarge, AppTextStyles.bodyLarge);
    expect(typography.labelSmall, AppTextStyles.labelSmall);
    expect(typography.label, AppTextStyles.label);
  });

  test('copyWith overrides only the given field', () {
    final base = AppTypography.standard();
    const override = TextStyleOverrideForTest();
    final copy = base.copyWith(body: override.style);

    expect(copy.body, override.style);
    expect(copy.heading, base.heading);
  });
}

/// Small helper so the test doesn't hardcode a random TextStyle inline.
class TextStyleOverrideForTest {
  const TextStyleOverrideForTest();
  TextStyle get style => const TextStyle(fontSize: 999);
}
