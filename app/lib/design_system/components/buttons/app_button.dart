import 'dart:async';

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:flutter/material.dart';

enum AppButtonVariant { primary, secondary, text }

/// The single button widget the app uses everywhere — primary (filled),
/// secondary (outlined) and text variants, each with default/disabled/
/// loading states. Loading replaces the label with a small custom
/// three-dot indicator tinted to the button's own foreground color, not
/// Flutter's default [CircularProgressIndicator] (CLAUDE.md §1.2).
///
/// Enforces a minimum 44×44 hit area regardless of visual/content size
/// (CLAUDE.md §1.6 accessibility rule).
class AppButton extends StatelessWidget {
  const AppButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.leadingIcon,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final IconData? leadingIcon;

  bool get _isEnabled => onPressed != null && !isLoading;

  @override
  Widget build(BuildContext context) {
    final child = isLoading
        ? _ButtonLoadingIndicator(color: _foregroundColor(context))
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leadingIcon != null) ...[
                Icon(leadingIcon, size: 18),
                const SizedBox(width: 8),
              ],
              // Flexible, not a bare Text: Turkish labels run long
              // ("Doğrulama e-postasını tekrar gönder") and a fixed-width
              // Text inside a min-size Row overflows the button rather
              // than wrapping. §1.6 item 5 rules that out.
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  // Two lines is where a button label stops being a label.
                  // Beyond that the text is the problem, not the layout.
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );

    final constrainedChild = ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 44, minHeight: 52),
      child: Center(child: child),
    );

    return Semantics(
      button: true,
      enabled: _isEnabled,
      label: label,
      child: switch (variant) {
        AppButtonVariant.primary => ElevatedButton(
          onPressed: _isEnabled ? onPressed : null,
          child: constrainedChild,
        ),
        AppButtonVariant.secondary => OutlinedButton(
          onPressed: _isEnabled ? onPressed : null,
          style: OutlinedButton.styleFrom(
            foregroundColor: context.colors.textPrimary,
            side: BorderSide(color: context.colors.border),
            minimumSize: const Size(44, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.control),
            ),
          ),
          child: constrainedChild,
        ),
        AppButtonVariant.text => TextButton(
          onPressed: _isEnabled ? onPressed : null,
          child: constrainedChild,
        ),
      },
    );
  }

  Color _foregroundColor(BuildContext context) => switch (variant) {
    AppButtonVariant.primary => context.colors.onBrand,
    AppButtonVariant.secondary => context.colors.textPrimary,
    AppButtonVariant.text => context.colors.brand,
  };
}

class _ButtonLoadingIndicator extends StatefulWidget {
  const _ButtonLoadingIndicator({required this.color});

  final Color color;

  @override
  State<_ButtonLoadingIndicator> createState() =>
      _ButtonLoadingIndicatorState();
}

class _ButtonLoadingIndicatorState extends State<_ButtonLoadingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _startedOnce = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_startedOnce && !context.reducedMotion) {
      _startedOnce = true;
      unawaited(_controller.repeat());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 32,
      height: 8,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(3, (index) {
              final t = context.reducedMotion
                  ? 1.0
                  : ((_controller.value * 3 - index) % 1).clamp(0.0, 1.0);
              final opacity =
                  0.3 +
                  0.7 *
                      (1 - (t - 0.5).abs() * 2).clamp(
                        0.0,
                        1.0,
                      );
              return Opacity(
                opacity: context.reducedMotion ? 0.85 : opacity,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: widget.color,
                    shape: BoxShape.circle,
                  ),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}
