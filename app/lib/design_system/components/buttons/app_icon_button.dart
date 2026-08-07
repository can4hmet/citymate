import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:flutter/material.dart';

/// A round icon button on a quiet fill, optionally captioned.
///
/// The reference direction uses these in a row as a shortcut rail, and the
/// reason they work is that the circles are all the same neutral: the row
/// reads as one instrument, and the icons do the distinguishing. Giving
/// each circle its own hue is exactly the thing this design system stopped
/// doing.
///
/// [selected] fills the circle with the brand instead, which is the only
/// emphasis available — and the only one needed.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    super.key,
    this.caption,
    this.selected = false,
  });

  final IconData icon;

  /// Required: an icon-only control is unusable by a screen reader without
  /// it, so it is not optional (CLAUDE.md §1.6).
  final String semanticLabel;
  final VoidCallback? onPressed;

  /// Shown under the circle. The label is part of the control's hit area.
  final String? caption;
  final bool selected;

  static const double _diameter = 52;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = onPressed != null;

    final foreground = !enabled
        ? colors.textTertiary
        : selected
        ? colors.onBrand
        : colors.textPrimary;

    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label: semanticLabel,
      excludeSemantics: true,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(_diameter / 2),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.half),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: _diameter,
                height: _diameter,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? colors.brand : colors.surfaceMuted,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 22, color: foreground),
              ),
              if (caption != null) ...[
                const SizedBox(height: AppSpacing.space1),
                SizedBox(
                  width: 72,
                  child: Text(
                    caption!,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.typography.bodySmall.copyWith(
                      color: colors.textSecondary,
                      fontSize: 12,
                      height: 1.25,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
