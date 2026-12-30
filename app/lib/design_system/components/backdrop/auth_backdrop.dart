import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter/material.dart';

/// One static pool of light behind the sign-in and settings surfaces.
class AuthBackdrop extends StatelessWidget {
  const AuthBackdrop({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (context.colors.highContrast) {
      return DecoratedBox(
        decoration: BoxDecoration(color: context.colors.background),
        child: child,
      );
    }
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = dark ? context.colors.background : context.colors.voidColor;
    final glow = AppColors.gradientMid.withValues(alpha: dark ? .22 : .16);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? null : base,
        gradient: RadialGradient(
          center: dark
              ? const Alignment(-.85, -.95)
              : const Alignment(-.85, -.75),
          radius: dark ? 1.12 : 1.5,
          // A gradient can replace the decoration's colour. Bake the dark
          // ground into both stops so the parent never shows through.
          colors: dark
              ? [Color.alphaBlend(glow, base), base]
              : [glow, base.withValues(alpha: 0)],
        ),
      ),
      child: child,
    );
  }
}
