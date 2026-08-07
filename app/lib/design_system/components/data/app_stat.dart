import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:flutter/material.dart';

/// A single figure, said plainly: a small quiet caption, then the number
/// large, then its unit.
///
/// This is the workhorse of the direction. Where a busier interface would
/// reach for a coloured badge or an icon to make a number feel important,
/// this makes it important by setting it large against a lot of quiet — so
/// a row of these reads at a glance with no colour spent at all.
///
/// CityMate has figures everywhere: a rating, a distance, a fare, a
/// journey time, how many stops away something is.
class AppStat extends StatelessWidget {
  const AppStat({
    required this.label,
    required this.value,
    super.key,
    this.unit,
    this.trailing,
  });

  /// The quiet caption above the figure, e.g. "PUAN".
  final String label;

  /// The figure itself, e.g. "4.8".
  final String value;

  /// What the figure is measured in, e.g. "km" — set beside it, smaller.
  final String? unit;

  /// An optional mark under the figure, such as a category dot. Kept as a
  /// slot rather than a colour parameter so this widget never has to know
  /// what the colour means.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Semantics(
      label: '$label: $value ${unit ?? ''}'.trim(),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label.toUpperCase(),
            style: typography.labelSmall.copyWith(
              color: colors.textTertiary,
              letterSpacing: 0.9,
            ),
          ),
          const SizedBox(height: AppSpacing.space1),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: typography.headingLarge.copyWith(
                  color: colors.textPrimary,
                  fontSize: 26,
                  height: 1,
                ),
              ),
              if (unit != null) ...[
                const SizedBox(width: AppSpacing.half),
                Text(
                  unit!,
                  style: typography.bodySmall.copyWith(
                    color: colors.textTertiary,
                  ),
                ),
              ],
            ],
          ),
          if (trailing != null) ...[
            const SizedBox(height: AppSpacing.space1),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// Several [AppStat]s across one card, parted by hairlines.
///
/// The rules are what make it read as one instrument rather than three
/// loose numbers, and they cost nothing but a pixel of the quietest
/// neutral in the palette.
class AppStatRow extends StatelessWidget {
  const AppStatRow({required this.stats, super.key});

  final List<AppStat> stats;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < stats.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space2,
                ),
                child: VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: colors.hairline,
                ),
              ),
            Expanded(child: stats[i]),
          ],
        ],
      ),
    );
  }
}
