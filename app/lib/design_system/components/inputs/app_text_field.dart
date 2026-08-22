import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The single text input used everywhere — default/focused/error/success/
/// disabled states, live validation (runs [validator] on every change, not
/// only on submit), and a built-in obscure-text toggle for password fields.
///
/// **The label sits above the field, always.** This used to be Material's
/// floating `labelText`, which is placeholder-as-label: before you focus
/// it, the field's name is *inside* the box and there is nothing else
/// there; once you type, the name shrinks into the border. That pattern
/// leaves a form with no persistent labels to scan, and it fails outright
/// for anyone who tabs through, autofills, or comes back to check what
/// they entered. A static label above the box costs one line of vertical
/// space and never disappears.
///
/// [hint] is optional and genuinely a hint — an example of the expected
/// input, not a restatement of the label.
class AppTextField extends StatefulWidget {
  const AppTextField({
    required this.label,
    super.key,
    this.controller,
    this.hint,
    this.helperText,
    this.validator,
    this.obscureText = false,
    this.enabled = true,
    this.keyboardType,
    this.onChanged,
    this.textInputAction,
    this.onSubmitted,
    this.focusNode,
    this.autofillHints,
    this.errorText,
    this.autofocus = false,
    this.inputFormatters,
    this.leadingIcon,
    this.labelAction,
  });

  final String label;

  /// A control sharing the label's line, pushed to the right edge.
  ///
  /// Exists for one case and it is worth the parameter: "Şifremi unuttum".
  /// As its own right-aligned row under the password field it cost a full
  /// 44px line of the screen and floated between two controls it belonged
  /// to neither of. On the label's line it is unmistakably *this field's*
  /// escape hatch, and the row it used to occupy is what lets sign-in fit
  /// a phone without scrolling.
  final Widget? labelAction;

  /// Optional glyph inside the box, before the text.
  ///
  /// Not decoration and not a substitute for the label above: it is a
  /// second, faster cue for the two fields people scan for rather than
  /// read — the address one and the secret one. Everything else does
  /// without, because a form where every row carries an icon has no
  /// emphasis left to spend.
  final IconData? leadingIcon;
  final TextEditingController? controller;

  /// An example of what goes in the box. Never a copy of [label].
  final String? hint;

  final String? helperText;
  final String? Function(String? value)? validator;
  final bool obscureText;
  final bool enabled;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;

  /// "next" on every field but the last, so the keyboard moves the user
  /// through a form instead of dismissing itself after the first field.
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focusNode;

  /// Lets the platform password manager offer to fill and, on sign-up, to
  /// save. Without these a user with a manager has to leave the app.
  final Iterable<String>? autofillHints;

  /// An error decided elsewhere — usually the server's answer. Shown in
  /// place of the local validator's message, because a field that says
  /// "looks fine" under a failed submit is worse than saying nothing.
  final String? errorText;

  final bool autofocus;
  final List<TextInputFormatter>? inputFormatters;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  String? _errorText;
  late bool _obscured;
  bool _touched = false;

  @override
  void initState() {
    super.initState();
    _obscured = widget.obscureText;
  }

  void _handleChanged(String value) {
    setState(() {
      _touched = true;
      _errorText = widget.validator?.call(value);
    });
    widget.onChanged?.call(value);
  }

  bool get _isValid =>
      _touched && _errorText == null && widget.validator != null;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final shownError = widget.errorText ?? _errorText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _LabelRow(
          label: Text(
            widget.label,
            style: AppTextStyles.bodySmall
                .weighted(FontWeight.w700)
                .copyWith(
                  color: widget.enabled
                      ? colors.textSecondary
                      : colors.textTertiary,
                ),
          ),
          action: widget.labelAction,
        ),
        const SizedBox(height: AppSpacing.half),
        TextField(
          controller: widget.controller,
          focusNode: widget.focusNode,
          autofocus: widget.autofocus,
          enabled: widget.enabled,
          obscureText: widget.obscureText && _obscured,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          onSubmitted: widget.onSubmitted,
          autofillHints: widget.autofillHints,
          inputFormatters: widget.inputFormatters,
          onChanged: _handleChanged,
          style: context.typography.body.copyWith(color: colors.textPrimary),
          decoration: InputDecoration(
            hintText: widget.hint,
            prefixIcon: widget.leadingIcon == null
                ? null
                : Icon(
                    widget.leadingIcon,
                    size: 19,
                    color: widget.enabled
                        ? colors.textTertiary
                        : colors.textTertiary.withValues(alpha: 0.5),
                  ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 44,
              minHeight: 44,
            ),
            // Kept out of the decoration entirely: the label is a sibling
            // above, so Material has nothing to float.
            helperText: shownError == null ? widget.helperText : null,
            errorText: shownError,
            suffixIcon: widget.obscureText
                ? IconButton(
                    icon: Icon(
                      _obscured ? AppIcons.reveal : AppIcons.conceal,
                      size: 20,
                    ),
                    tooltip: _obscured ? 'Şifreyi göster' : 'Şifreyi gizle',
                    onPressed: widget.enabled
                        ? () => setState(() => _obscured = !_obscured)
                        : null,
                  )
                : _isValid && shownError == null
                ? Icon(AppIcons.fieldValid, size: 20, color: colors.success)
                : null,
            isDense: true,
            // 13 vertical, not 16: with the label sitting outside the box
            // the field only has to hold one line of text, and at 16 it
            // was a 56px slab. 13 lands the whole control at 46px, which
            // is still over the 44px touch floor §1.6 sets, and lets a
            // five-field form fit a phone without scrolling.
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space2,
              vertical: 13,
            ),
          ),
        ),
      ],
    );
  }
}

/// The label line, with an optional control sharing it.
///
/// A [Wrap] rather than a [Row], because the two do not always fit on one
/// line and the failure modes of the alternatives are both worse than
/// wrapping. A Row overflows outright: "Şifre" beside "Şifremi unuttum" at
/// the third notch of the Android font slider needs 297 logical pixels of a
/// 272-pixel column. Letting the action ellipsise instead turns a link into
/// "Şifremi unu…", which is not a control anybody can read.
///
/// So when they fit, `spaceBetween` puts the label against the left edge
/// and the action against the right. When they do not, the action takes the
/// line below — still under its own field, still one tap, and the layout
/// costs a row only on the screens that genuinely need one.
class _LabelRow extends StatelessWidget {
  const _LabelRow({required this.label, this.action});

  final Widget label;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    if (action == null) return label;

    // Stretched to the column's full width first. A Wrap sizes itself to
    // its children under loose constraints, and `spaceBetween` with no
    // leftover space to hand out puts the action flush against the label —
    // "Şifre Şifremi unuttum" as one run-on phrase, which is what shipped
    // to the emulator before this line existed.
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [label, action!],
      ),
    );
  }
}
