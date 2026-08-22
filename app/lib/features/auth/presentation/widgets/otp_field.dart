import 'dart:math' as math;

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Six digits, six boxes.
///
/// **One real field under six drawn boxes, not six fields.** Six separate
/// `TextField`s is the obvious build and it is the one that breaks: paste
/// puts all six digits in the first box, backspace on an empty box does
/// nothing, the SMS autofill fills box one and stops, and a screen reader
/// announces six unlabelled inputs. Here there is a single hidden field
/// holding the whole code — so paste, autofill, backspace and selection
/// all behave the way the platform intends — and the boxes are just a
/// drawing of its contents.
///
/// The boxes still have to *look* like inputs, so the one holding the
/// caret carries the focus ring and a blinking bar of its own.
class OtpField extends StatefulWidget {
  const OtpField({
    required this.controller,
    required this.onCompleted,
    super.key,
    this.enabled = true,
    this.hasError = false,
  });

  final TextEditingController controller;

  /// Fired the moment the sixth digit lands. Submitting on completion is
  /// the whole point of a code field: a "Doğrula" button that has to be
  /// pressed after typing six digits is a button pressed by everyone,
  /// every time, for no decision.
  final ValueChanged<String> onCompleted;

  final bool enabled;

  /// Turns every box red. Set after a rejected code, cleared on the next
  /// keystroke by the caller.
  final bool hasError;

  static const int length = 6;

  @override
  State<OtpField> createState() => _OtpFieldState();
}

class _OtpFieldState extends State<OtpField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    _focus.dispose();
    super.dispose();
  }

  void _onChanged() {
    setState(() {});
    final code = widget.controller.text;
    if (code.length == OtpField.length) widget.onCompleted(code);
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.controller.text;

    return Semantics(
      label: 'Altı haneli doğrulama kodu',
      textField: true,
      child: Stack(
        children: [
          // The real field, invisible but present: it must stay in the tree
          // and stay focusable, because it is what the keyboard, the
          // clipboard and the SMS autofill talk to.
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              child: TextField(
                controller: widget.controller,
                focusNode: _focus,
                enabled: widget.enabled,
                autofocus: true,
                keyboardType: TextInputType.number,
                // The Android SMS Retriever and the iOS keyboard both key
                // off this hint; without it the code has to be typed by
                // hand from the notification shade.
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(OtpField.length),
                ],
                showCursor: false,
                style: const TextStyle(height: 0.01, color: Colors.transparent),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          ),
          GestureDetector(
            onTap: widget.enabled ? _focus.requestFocus : null,
            behavior: HitTestBehavior.opaque,
            // **The boxes shrink; they do not overflow.** Six 46px boxes
            // plus their gaps need 276px, and a 320px phone with the
            // panel's padding leaves 240. Sizing them from the width that
            // is actually available is the difference between a code field
            // and a striped overflow warning on the smallest screen still
            // in real use.
            child: LayoutBuilder(
              builder: (context, constraints) {
                const gap = 8.0;
                final width = math.min<double>(
                  46,
                  (constraints.maxWidth - gap * (OtpField.length - 1)) /
                      OtpField.length,
                );

                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < OtpField.length; i++) ...[
                      if (i > 0) const SizedBox(width: gap),
                      _Box(
                        width: width,
                        digit: i < code.length ? code[i] : null,
                        // The caret box is the next empty one, or the last
                        // one once all six are in.
                        active:
                            _focus.hasFocus &&
                            widget.enabled &&
                            (i == code.length ||
                                (code.length == OtpField.length &&
                                    i == OtpField.length - 1)),
                        hasError: widget.hasError,
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({
    required this.width,
    required this.digit,
    required this.active,
    required this.hasError,
  });

  final double width;
  final String? digit;
  final bool active;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final border = hasError
        ? colors.error
        : active
        ? colors.brand
        : colors.border;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: width,
      // Kept in proportion so a narrow phone gets narrower boxes rather
      // than tall thin ones.
      height: math.max<double>(48, width * 1.26),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: border, width: active || hasError ? 2 : 1),
      ),
      child: Text(
        digit ?? '',
        style: AppTextStyles.heading.copyWith(
          color: hasError ? colors.error : colors.textPrimary,
        ),
      ),
    );
  }
}
