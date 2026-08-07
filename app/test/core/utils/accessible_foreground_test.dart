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
    expect(accessibleForegroundFor(AppColors.categoryBarber), Colors.white);
    expect(accessibleForegroundFor(AppColors.transitTram), Colors.white);
  });
}
