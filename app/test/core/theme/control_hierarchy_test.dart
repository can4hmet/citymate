import 'package:citymate/core/theme/app_color_scheme.dart';
import 'package:citymate/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Guards the distinction between a control you type into and a control you
/// press.
///
/// This exists because the two collapsed into each other once already: the
/// disabled primary button and the text field were both filled with
/// `surfaceMuted`, at the same radius and the same height. On the sign-in
/// screen that put a disabled "Giriş yap" directly under two fields, where
/// it read as a third field rather than a button. Nothing failed — every
/// test passed, contrast was fine, no overflow — it was only visible on a
/// device.
///
/// A colour-equality assertion is a blunt instrument, but it is exactly the
/// blunt instrument that would have caught it.
void main() {
  for (final theme in {
    'light': AppTheme.light(),
    'dark': AppTheme.dark(),
  }.entries) {
    group(theme.key, () {
      final data = theme.value;
      final colors = data.extension<AppColorScheme>()!;

      test('a disabled button does not look like a text field', () {
        final buttonStyle = data.elevatedButtonTheme.style!;
        final disabledFill = buttonStyle.backgroundColor!.resolve({
          WidgetState.disabled,
        });
        final fieldFill = data.inputDecorationTheme.fillColor;

        expect(
          disabledFill,
          isNot(fieldFill),
          reason: 'same fill makes a disabled button read as an input',
        );
      });

      test('a disabled button keeps an outline, so it still reads as a '
          'button', () {
        final side = data.elevatedButtonTheme.style!.side!.resolve({
          WidgetState.disabled,
        });

        expect(side, isNotNull);
        expect(side!.color, colors.border);
        expect(
          side.width,
          greaterThan(0),
          reason: 'the outline is the only thing left saying "button"',
        );
      });

      test('an enabled button has no outline — the fill carries it', () {
        final side = data.elevatedButtonTheme.style!.side!.resolve({});
        expect(side, BorderSide.none);
      });

      test('the primary button is filled with the brand colour', () {
        final fill = data.elevatedButtonTheme.style!.backgroundColor!.resolve(
          {},
        );
        expect(fill, colors.brand);
      });
    });
  }
}
