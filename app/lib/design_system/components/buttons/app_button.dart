import 'dart:async';

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/components/backdrop/grain_overlay.dart';
import 'package:citymate/design_system/tokens/app_gradients.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:flutter/material.dart';

enum AppButtonVariant { primary, secondary, text }

/// The single button widget the app uses everywhere — primary (filled),
/// secondary (outlined) and text variants, each with default/disabled/
/// loading states. Loading replaces the label with a small custom
/// three-dot indicator tinted to the button's own foreground color, not
/// Flutter's default [CircularProgressIndicator] (CLAUDE.md §1.2).
///
/// Two tactile touches, both grounded in what CLAUDE.md §1.3 asks for —
/// checking real references before adding motion, not inventing it from
/// nothing:
///
/// * A press settles the button to 97% scale rather than only showing
///   Material's ripple. This is the category of detail 60fps.design
///   catalogues as what separates an interface that merely responds from
///   one that feels handled — reviewed as this component's third
///   reference alongside the product's own transit-line motion language.
/// * The primary variant carries a soft glow in its own brand colour while
///   enabled. Uiverse's glowing-button components use exactly this
///   technique — a blurred shadow in the element's own hue — and its
///   "readability first" caveat is followed here too: the glow is switched
///   off for the disabled state, which was deliberately made *quieter*
///   elsewhere in this file so it would not be mistaken for a live control.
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
    this.trailingIcon,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final IconData? leadingIcon;

  /// A glyph after the label, for a button that carries the user forward
  /// rather than confirming something in place. Only the primary action on
  /// a screen ever gets one — an arrow on two buttons at once says neither
  /// is the way on.
  final IconData? trailingIcon;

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
              if (trailingIcon != null) ...[
                const SizedBox(width: 8),
                Icon(trailingIcon, size: 18),
              ],
            ],
          );

    final constrainedChild = ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 44, minHeight: 52),
      child: Center(child: child),
    );

    final button = switch (variant) {
      // Enabled: the signature gradient, painted directly rather than
      // through ElevatedButtonThemeData, which only resolves a flat
      // Color. Disabled falls back to the plain themed ElevatedButton —
      // hollow and quiet, exactly the state control_hierarchy_test.dart
      // pins, and there is no gradient to paint on a button nobody can
      // press anyway.
      AppButtonVariant.primary when _isEnabled => _GradientPrimaryButton(
        onPressed: onPressed,
        child: constrainedChild,
      ),
      AppButtonVariant.primary => ElevatedButton(
        onPressed: null,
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
    };

    // The glow now comes from the gradient's own bottom stop rather than
    // the flat brand swatch — it reads as light spilling off the button's
    // own fill instead of a colour applied on top of it.
    final glowing = variant == AppButtonVariant.primary && _isEnabled
        ? _GlowingButton(
            color: AppGradients.vertical.colors.last,
            child: button,
          )
        : button;

    return Semantics(
      button: true,
      enabled: _isEnabled,
      label: isLoading ? label : null,
      child: _PressableScale(enabled: _isEnabled, child: glowing),
    );
  }

  Color _foregroundColor(BuildContext context) => switch (variant) {
    AppButtonVariant.primary => context.colors.onBrand,
    AppButtonVariant.secondary => context.colors.textPrimary,
    AppButtonVariant.text => context.colors.accent,
  };
}

/// A soft blurred shadow in the button's own fill colour, sitting behind
/// it. Not a new colour: brand-hued, at low opacity, so it reads as the
/// surface having weight rather than as decoration bolted on.
/// The primary button's enabled fill: the signature diagonal gradient, a
/// faint grain so a 52px-tall flat gradient does not read as a CSS
/// swatch, and Material's own ink response layered on top so a press still
/// ripples.
class _GradientPrimaryButton extends StatelessWidget {
  const _GradientPrimaryButton({required this.onPressed, required this.child});

  final VoidCallback? onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.control),
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: AppGradients.primaryButton),
        child: Stack(
          children: [
            const Positioned.fill(
              child: GrainOverlay(opacity: 0.045),
            ),
            Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onPressed,
                child: DefaultTextStyle.merge(
                  style: const TextStyle(color: Colors.white),
                  child: IconTheme.merge(
                    data: const IconThemeData(color: Colors.white),
                    child: child,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlowingButton extends StatelessWidget {
  const _GlowingButton({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.control),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.38),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Scales its child down slightly on press, back up on release.
///
/// A [Listener] rather than a [GestureDetector]: the button underneath
/// already owns the tap gesture (it is what calls `onPressed`), and a
/// second gesture recogniser layered on top would contest the gesture
/// arena with it. Listener only observes the raw pointer, so the scale is
/// a passive visual response and the button's own gesture handling is
/// never touched.
class _PressableScale extends StatefulWidget {
  const _PressableScale({required this.enabled, required this.child});

  final bool enabled;
  final Widget child;

  @override
  State<_PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<_PressableScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = context.reducedMotion;
    final scale = widget.enabled && _pressed && !reduced ? 0.97 : 1.0;

    return Listener(
      onPointerDown: widget.enabled ? (_) => _setPressed(true) : null,
      onPointerUp: widget.enabled ? (_) => _setPressed(false) : null,
      onPointerCancel: widget.enabled ? (_) => _setPressed(false) : null,
      child: AnimatedScale(
        scale: scale,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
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
