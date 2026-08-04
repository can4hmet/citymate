import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:flutter/material.dart';

enum AppCardVariant { elevated, outlined }

/// The single card surface used everywhere — a soft custom shadow for
/// [AppCardVariant.elevated] instead of Material's default elevation, and a
/// themed border for [AppCardVariant.outlined]. Optional [onTap] makes it
/// interactive with a proper ≥44px-friendly ripple; omitting it renders a
/// plain, non-interactive surface (no dead ripple on static cards).
class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    super.key,
    this.variant = AppCardVariant.elevated,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.space2),
  });

  final Widget child;
  final AppCardVariant variant;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final radius = BorderRadius.circular(AppRadii.card);

    final decoration = BoxDecoration(
      color: colors.surface,
      borderRadius: radius,
      border: Border.all(
        color: colors.border,
        width: variant == AppCardVariant.outlined ? 1.5 : 1,
      ),
      boxShadow: variant == AppCardVariant.elevated
          ? [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.24),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ]
          : null,
    );

    final content = Padding(padding: padding, child: child);

    if (onTap == null) {
      return DecoratedBox(decoration: decoration, child: content);
    }

    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: DecoratedBox(decoration: decoration, child: content),
      ),
    );
  }
}
