import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The single text input used everywhere — default/focused/error/success/
/// disabled states, live validation (runs [validator] on every change, not
/// only on submit), and a built-in obscure-text toggle for password fields.
class AppTextField extends StatefulWidget {
  const AppTextField({
    required this.label,
    super.key,
    this.controller,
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
  });

  final String label;
  final TextEditingController? controller;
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

    return TextField(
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
        labelText: widget.label,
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
            ? Icon(AppIcons.fieldValid, size: 20, color: colors.brand)
            : null,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space2,
          vertical: AppSpacing.space2,
        ),
      ),
    );
  }
}
