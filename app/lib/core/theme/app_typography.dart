import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';

/// [ThemeExtension] wrapper around [AppTextStyles], the canonical access
/// pattern app code should use (via `context.typography.body` etc.).
@immutable
class AppTypography extends ThemeExtension<AppTypography> {
  const AppTypography({
    required this.display,
    required this.displayLarge,
    required this.heading,
    required this.headingLarge,
    required this.bodySmall,
    required this.body,
    required this.bodyLarge,
    required this.labelSmall,
    required this.label,
  });

  factory AppTypography.standard() => const AppTypography(
    display: AppTextStyles.display,
    displayLarge: AppTextStyles.displayLarge,
    heading: AppTextStyles.heading,
    headingLarge: AppTextStyles.headingLarge,
    bodySmall: AppTextStyles.bodySmall,
    body: AppTextStyles.body,
    bodyLarge: AppTextStyles.bodyLarge,
    labelSmall: AppTextStyles.labelSmall,
    label: AppTextStyles.label,
  );

  final TextStyle display;
  final TextStyle displayLarge;
  final TextStyle heading;
  final TextStyle headingLarge;
  final TextStyle bodySmall;
  final TextStyle body;
  final TextStyle bodyLarge;
  final TextStyle labelSmall;
  final TextStyle label;

  @override
  AppTypography copyWith({
    TextStyle? display,
    TextStyle? displayLarge,
    TextStyle? heading,
    TextStyle? headingLarge,
    TextStyle? bodySmall,
    TextStyle? body,
    TextStyle? bodyLarge,
    TextStyle? labelSmall,
    TextStyle? label,
  }) {
    return AppTypography(
      display: display ?? this.display,
      displayLarge: displayLarge ?? this.displayLarge,
      heading: heading ?? this.heading,
      headingLarge: headingLarge ?? this.headingLarge,
      bodySmall: bodySmall ?? this.bodySmall,
      body: body ?? this.body,
      bodyLarge: bodyLarge ?? this.bodyLarge,
      labelSmall: labelSmall ?? this.labelSmall,
      label: label ?? this.label,
    );
  }

  @override
  AppTypography lerp(ThemeExtension<AppTypography>? other, double t) {
    if (other is! AppTypography) return this;
    return AppTypography(
      display: TextStyle.lerp(display, other.display, t)!,
      displayLarge: TextStyle.lerp(displayLarge, other.displayLarge, t)!,
      heading: TextStyle.lerp(heading, other.heading, t)!,
      headingLarge: TextStyle.lerp(headingLarge, other.headingLarge, t)!,
      bodySmall: TextStyle.lerp(bodySmall, other.bodySmall, t)!,
      body: TextStyle.lerp(body, other.body, t)!,
      bodyLarge: TextStyle.lerp(bodyLarge, other.bodyLarge, t)!,
      labelSmall: TextStyle.lerp(labelSmall, other.labelSmall, t)!,
      label: TextStyle.lerp(label, other.label, t)!,
    );
  }
}
