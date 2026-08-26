import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';

/// One titled block of settings.
///
/// **Grouped into cards rather than run as one long list**, because §4's
/// settings tree is eleven headings deep and a flat column of sixty rows is
/// a wall: a card gives the eye somewhere to stop, and the heading above it
/// says what the next few rows are about before any of them is read.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({
    required this.title,
    required this.children,
    super.key,
    this.icon,
    this.footnote,
  });

  final String title;
  final IconData? icon;
  final List<Widget> children;

  /// A quiet line under the card, for the sentence a row cannot carry.
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.half,
            0,
            AppSpacing.half,
            AppSpacing.space1 + 2,
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: colors.textTertiary),
                const SizedBox(width: AppSpacing.half + 2),
              ],
              Flexible(
                child: Text(
                  title.toUpperCase(),
                  style: AppTextStyles.labelSmall.copyWith(
                    color: colors.textTertiary,
                    letterSpacing: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(
              color: colors.hairline.withValues(alpha: isDark ? 1 : 0.8),
            ),
            boxShadow: isDark
                ? const []
                : [
                    BoxShadow(
                      color: const Color(0xFF122136).withValues(alpha: 0.05),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.card),
            child: Column(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      thickness: 1,
                      indent: 54,
                      color: colors.hairline,
                    ),
                  children[i],
                ],
              ],
            ),
          ),
        ),
        if (footnote != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.half + 2,
              AppSpacing.space1,
              AppSpacing.half + 2,
              0,
            ),
            child: Text(
              footnote!,
              style: AppTextStyles.bodySmall.copyWith(
                color: colors.textTertiary,
                height: 1.45,
              ),
            ),
          ),
      ],
    );
  }
}

/// What the control at the end of a settings row is.
enum SettingsTrailing {
  /// Goes somewhere. A chevron.
  navigate,

  /// Shows a value and can be changed. The value, then a chevron.
  value,

  /// Not built yet. Says so, in a word, and opens an explanation.
  ///
  /// §1.6 forbids a row that does nothing; it does not forbid a row that
  /// says honestly that its feature has not landed. The tree is the map of
  /// the product — hiding half of it until each piece ships would leave a
  /// settings screen that changes shape every release.
  soon,

  /// Premium. A small gold lock (§10).
  premium,

  /// Destructive. The label is drawn in the error colour.
  danger,
}

/// One row of a settings card.
class SettingsRow extends StatefulWidget {
  const SettingsRow({
    required this.icon,
    required this.label,
    required this.onTap,
    super.key,
    this.subtitle,
    this.value,
    this.trailing = SettingsTrailing.navigate,
  });

  final IconData icon;
  final String label;

  /// One line under the label, where the label alone would be a riddle.
  final String? subtitle;

  /// The current setting, shown at the end of the row.
  final String? value;

  final SettingsTrailing trailing;
  final VoidCallback onTap;

  @override
  State<SettingsRow> createState() => _SettingsRowState();
}

class _SettingsRowState extends State<SettingsRow> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final still = context.reducedMotion;
    final danger = widget.trailing == SettingsTrailing.danger;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final tint = danger ? colors.error : colors.textPrimary;

    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: still ? Duration.zero : const Duration(milliseconds: 120),
          color: _pressed
              ? colors.surfaceMuted.withValues(alpha: isDark ? 0.6 : 0.8)
              : Colors.transparent,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space2,
            vertical: 13,
          ),
          child: Row(
            children: [
              // A tinted well rather than a bare glyph: at this size a lone
              // 18pt icon in a list of twenty reads as noise, and the well
              // gives every row the same optical weight on the left.
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: danger
                      ? colors.error.withValues(alpha: 0.12)
                      : colors.surfaceMuted.withValues(
                          alpha: isDark ? 0.9 : 0.75,
                        ),
                  borderRadius: BorderRadius.circular(AppRadii.small - 2),
                ),
                child: Icon(
                  widget.icon,
                  size: 16,
                  color: danger ? colors.error : colors.textSecondary,
                ),
              ),
              const SizedBox(width: AppSpacing.space2 - 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.label,
                      style: AppTextStyles.body.copyWith(color: tint),
                    ),
                    if (widget.subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        widget.subtitle!,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: colors.textTertiary,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.space1),
              _Trailing(kind: widget.trailing, value: widget.value),
            ],
          ),
        ),
      ),
    );
  }
}

class _Trailing extends StatelessWidget {
  const _Trailing({required this.kind, required this.value});

  final SettingsTrailing kind;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return switch (kind) {
      SettingsTrailing.navigate || SettingsTrailing.danger => Icon(
        AppIcons.forward,
        size: 17,
        color: colors.textTertiary,
      ),
      SettingsTrailing.value => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value != null)
            Text(
              value!,
              style: AppTextStyles.bodySmall.copyWith(
                color: colors.textSecondary,
              ),
            ),
          const SizedBox(width: AppSpacing.half + 2),
          Icon(AppIcons.forward, size: 17, color: colors.textTertiary),
        ],
      ),
      SettingsTrailing.premium => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: colors.premiumGold.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(AppIcons.premiumLock, size: 12, color: colors.premiumGold),
            const SizedBox(width: 4),
            Text(
              'Premium',
              style: AppTextStyles.labelSmall.copyWith(
                color: colors.premiumGold,
              ),
            ),
          ],
        ),
      ),
      SettingsTrailing.soon => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.gradientMid.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
        child: Text(
          'yakında',
          style: AppTextStyles.labelSmall.copyWith(color: colors.brand),
        ),
      ),
    };
  }
}
