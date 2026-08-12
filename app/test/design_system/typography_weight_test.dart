import 'dart:io';

import 'package:citymate/core/theme/app_typography.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Both app fonts ship as one variable file with a `wght` axis, and a
/// `fontWeight` on its own does not move that axis — it only picks which
/// registered face to load, and there is exactly one face per family here.
/// So for a long while every style in the app rendered at its font's axis
/// default: Baloo 2 at 400 and Manrope at **200**, whatever the token
/// asked for. Display, heading, body and label all came out at the same
/// visual weight, which is the flat, hierarchy-free text §1.2 forbids —
/// arrived at by accident, and invisible to every other test in the suite
/// because the `fontWeight` field was set correctly the whole time.
///
/// These tests assert the thing that actually renders.
void main() {
  double axisOf(TextStyle style) {
    final variations = style.fontVariations;
    expect(
      variations,
      isNotNull,
      reason:
          'a style with no fontVariations renders at the font axis default '
          '(Manrope 200 / Baloo 2 400), not at its fontWeight',
    );
    final wght = variations!.firstWhere(
      (v) => v.axis == 'wght',
      orElse: () => throw StateError('no wght axis on $style'),
    );
    return wght.value;
  }

  /// Every named token, so a new one cannot be added without a variation.
  final tokens = <String, TextStyle>{
    'display': AppTextStyles.display,
    'displayLarge': AppTextStyles.displayLarge,
    'heading': AppTextStyles.heading,
    'headingLarge': AppTextStyles.headingLarge,
    'bodySmall': AppTextStyles.bodySmall,
    'body': AppTextStyles.body,
    'script': AppTextStyles.script,
    'bodyLarge': AppTextStyles.bodyLarge,
    'labelSmall': AppTextStyles.labelSmall,
    'label': AppTextStyles.label,
  };

  test('every token carries a wght variation matching its fontWeight', () {
    tokens.forEach((name, style) {
      final declared = (style.fontWeight!.index + 1) * 100;
      expect(
        axisOf(style),
        declared.toDouble(),
        reason: '$name asks for $declared but renders at ${axisOf(style)}',
      );
    });
  });

  test('the theme extension carries the variations through', () {
    final typography = AppTypography.standard();
    expect(axisOf(typography.display), 800);
    expect(axisOf(typography.heading), 700);
    expect(axisOf(typography.body), 500);
    expect(axisOf(typography.label), 800);
  });

  test('there is real weight separation between the roles', () {
    // The defect this file exists for produced one weight everywhere, so
    // the assertion that catches it is that the roles actually differ.
    expect(
      axisOf(AppTextStyles.display) - axisOf(AppTextStyles.body),
      greaterThanOrEqualTo(200),
    );
    expect(
      axisOf(AppTextStyles.heading),
      greaterThan(axisOf(AppTextStyles.body)),
    );
  });

  test('.weighted() is used instead of copyWith(fontWeight:)', () {
    // copyWith(fontWeight:) leaves fontVariations untouched, so it is a
    // silent no-op on these fonts. There is no way to detect that at run
    // time; the only reliable guard is that the call does not appear.
    final offenders = <String>[];
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      // The extension itself is the one legitimate caller.
      if (file.path.endsWith('app_text_styles.dart')) continue;
      final source = file.readAsStringSync();
      if (source.contains('fontWeight:')) offenders.add(file.path);
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'these set fontWeight directly, which does not change the rendered '
          'weight of a variable font — use TextStyle.weighted() instead',
    );
  });
}
