import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:flutter/material.dart';

/// Filter chip used for category/transit-type selection. Fully round
/// (CLAUDE.md §10), with an explicit selected/unselected/disabled visual
/// state rather than relying on Material's default [FilterChip] styling.
///
/// [color] optionally tints the selected fill (category pin colors reuse
/// this later); defaults to the theme's brand color.
class AppChip extends StatelessWidget {
  const AppChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    super.key,
    this.enabled = true,
    this.color,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final Color? color;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fill = color ?? colors.brandPrimary;

    final background = !enabled
        ? colors.elevatedSurface.withValues(alpha: 0.5)
        : selected
        ? fill
        : colors.elevatedSurface;

    final foreground = !enabled
        ? colors.textSecondary
        : selected
        ? Colors.white
        : colors.textPrimary;

    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.chip),
          onTap: enabled ? () => onSelected(!selected) : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space2,
              ),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(AppRadii.chip),
                border: Border.all(
                  color: selected ? fill : colors.border,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                label,
                style: context.typography.label.copyWith(color: foreground),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
