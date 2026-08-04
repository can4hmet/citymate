import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:flutter/material.dart';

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
  });

  final String label;
  final TextEditingController? controller;
  final String? helperText;
  final String? Function(String? value)? validator;
  final bool obscureText;
  final bool enabled;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;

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

    return TextField(
      controller: widget.controller,
      enabled: widget.enabled,
      obscureText: widget.obscureText && _obscured,
      keyboardType: widget.keyboardType,
      onChanged: _handleChanged,
      style: context.typography.body.copyWith(color: colors.textPrimary),
      decoration: InputDecoration(
        labelText: widget.label,
        helperText: _errorText == null ? widget.helperText : null,
        errorText: _errorText,
        suffixIcon: widget.obscureText
            ? IconButton(
                icon: Icon(
                  _obscured
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: widget.enabled
                    ? () => setState(() => _obscured = !_obscured)
                    : null,
              )
            : _isValid
            ? Icon(Icons.check_circle, color: colors.accent)
            : null,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space2,
          vertical: AppSpacing.space2,
        ),
      ),
    );
  }
}
