import 'package:citymate/core/theme/app_color_scheme.dart';
import 'package:citymate/core/theme/app_typography.dart';
import 'package:flutter/material.dart';

/// Shortcuts to the app's semantic theme extensions, so widget code reads
/// `context.colors.background` / `context.typography.body` instead of the
/// more verbose `Theme.of(context).extension<...>()!`.
extension AppThemeContext on BuildContext {
  AppColorScheme get colors => Theme.of(this).extension<AppColorScheme>()!;

  AppTypography get typography => Theme.of(this).extension<AppTypography>()!;
}
