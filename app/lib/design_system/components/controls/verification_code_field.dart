import 'dart:math' as math;

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// One native numeric field, with six visual slots. Completion never submits.
class VerificationCodeField extends StatelessWidget {
  const VerificationCodeField({
    required this.input,
    required this.width,
    required this.busy,
    required this.hasError,
    required this.accent,
    required this.onChanged,
    this.autofocus = true,
    this.obscure = false,
    super.key,
  });

  final TextEditingController input;
  final double width;
  final bool busy;
  final bool hasError;
  final Color accent;
  final VoidCallback onChanged;
  final bool autofocus;
  final bool obscure;

  // Align the real glyphs and native caret to the six underlines. Measure
  // a single tabular digit, never the code, at the user's text scale.
  TextStyle _digits(BuildContext context, double width) {
    final slot = (width - 4) / 6; // leave space for the caret
    final style = AppTextStyles.body
        .weighted(FontWeight.w700)
        .copyWith(
          fontSize: 30,
          height: 1.5,
          color: context.colors.textPrimary,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
    final glyph = TextPainter(
      text: TextSpan(text: obscure ? '•' : '0', style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final size = glyph.width;
    glyph.dispose();
    final scale = math.min<double>(1, (slot - 6) / size);
    return style.copyWith(
      fontSize: 30 * scale,
      letterSpacing: slot - size * scale,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // Native hit testing counts trailing letter spacing as part of a glyph.
    // Snap taps to the slot, leaving long press and keyboard navigation native.
    int? caret;
    final field = Semantics(
      label: 'Altı haneli doğrulama kodu',
      child: TextField(
        controller: input,
        autofocus: autofocus,
        obscureText: obscure,
        readOnly: busy,
        autocorrect: false,
        enableSuggestions: false,
        enableIMEPersonalizedLearning: false,
        keyboardType: TextInputType.number,
        autofillHints: obscure ? null : const [AutofillHints.oneTimeCode],
        textInputAction: TextInputAction.done,
        scrollPadding: const EdgeInsets.only(bottom: 120),
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(6),
        ],
        decoration: null,
        textDirection: TextDirection.ltr,
        cursorColor: accent,
        style: _digits(context, width),
        onTap: busy
            ? null
            : () {
                if (caret case final offset?) {
                  input.selection = TextSelection.collapsed(
                    offset: math.min(offset, input.text.length),
                  );
                }
              },
        onChanged: (_) => onChanged(),
      ),
    );
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        Listener(
          onPointerDown: (event) {
            caret = (event.localPosition.dx * 6 / (width - 4)).round();
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 54),
            alignment: Alignment.center,
            child: field,
          ),
        ),
        IgnorePointer(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7),
            child: Row(
              spacing: 12,
              children: [
                for (var i = 0; i < 6; i++)
                  Expanded(
                    child: Container(
                      height: 2,
                      color: hasError ? colors.error : accent,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
