import 'package:citymate/core/utils/accessible_foreground.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('picks a dark foreground for light accent colors', () {
    expect(accessibleForegroundFor(AppColors.categoryMarket), Colors.black87);
    expect(accessibleForegroundFor(AppColors.premiumGoldDark), Colors.black87);
  });

  test('picks a white foreground for dark/saturated accent colors', () {
    // Not a category/transit colour: those are now deliberately light
    // (L≈0.72) so they read brightly against a dark map — none of them are
    // dark enough to need a white glyph any more. The brand gradient's own
    // stops are the genuinely dark, saturated fills in this palette.
    expect(accessibleForegroundFor(AppColors.brand), Colors.white);
    expect(accessibleForegroundFor(AppColors.gradientBottom), Colors.white);
  });
}
