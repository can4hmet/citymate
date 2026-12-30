import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';

/// The insets and round controls are shared by the index, detail and edit pages.
const double settingsInset = AppSpacing.space2 + AppSpacing.half;
const double settingsRadius = AppRadii.control + 2;

class SettingsHeader extends StatelessWidget {
  const SettingsHeader({
    this.title,
    this.action,
    this.emblem,
    this.onBack,
    this.transparent = false,
    super.key,
  });

  final String? title;
  final Widget? action;
  final Widget? emblem;
  final VoidCallback? onBack;
  final bool transparent;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // At large sizes use the empty action slot before wrapping the title.
    final largeTitle = MediaQuery.textScalerOf(context).scale(18) > 24;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space2,
        vertical: AppSpacing.half,
      ),
      child: Row(
        children: [
          SettingsHeaderButton(
            label: 'Geri',
            icon: transparent ? AppIcons.back : AppIcons.previous,
            transparent: transparent,
            onPressed: onBack ?? () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: title == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: largeTitle ? 0 : AppSpacing.space1,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (emblem != null &&
                            MediaQuery.sizeOf(context).width >= 360 &&
                            !largeTitle) ...[
                          ExcludeSemantics(child: emblem),
                          const SizedBox(width: AppSpacing.space1),
                        ],
                        Flexible(
                          child: Semantics(
                            header: true,
                            child: Text(
                              title!,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.body
                                  .weighted(FontWeight.w800)
                                  .copyWith(
                                    color: colors.textPrimary,
                                    fontSize: 18,
                                    height: 1.28,
                                    letterSpacing: -.6,
                                  ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          if (action != null || !largeTitle)
            action ?? const SizedBox.square(dimension: 44),
        ],
      ),
    );
  }
}

class SettingsHeaderButton extends StatelessWidget {
  const SettingsHeaderButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.transparent = false,
    super.key,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool transparent;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 44,
    child: IconButton(
      tooltip: label,
      onPressed: onPressed,
      icon: Icon(icon, size: 21),
      style: IconButton.styleFrom(
        foregroundColor: Theme.of(context).brightness == Brightness.dark
            ? context.colors.accent
            : transparent
            ? context.colors.textPrimary
            : AppColors.gradientBottom,
        backgroundColor: transparent
            ? Colors.transparent
            : context.colors.surface.withValues(alpha: .84),
      ),
    ),
  );
}

/// The same category color follows the user from the list into its page.
class SettingsCategoryIcon extends StatelessWidget {
  const SettingsCategoryIcon({
    required this.icon,
    required this.tint,
    super.key,
  });

  final IconData icon;
  final Color tint;

  @override
  Widget build(BuildContext context) => Container(
    width: 30,
    height: 30,
    decoration: BoxDecoration(
      color: tint,
      borderRadius: BorderRadius.circular(AppRadii.small - 3),
      boxShadow: [
        BoxShadow(
          color: tint.withValues(alpha: .22),
          blurRadius: 7,
          offset: const Offset(0, 3),
          spreadRadius: -2,
        ),
      ],
    ),
    child: Icon(icon, size: 18, color: AppColors.onBrand),
  );
}

/// A single clipped surface per logical group. Only the index needs icon wells.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({
    required this.children,
    this.title,
    this.footnote,
    this.index = false,
    super.key,
  });

  final String? title;
  final String? footnote;
  final bool index;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = dark || colors.highContrast
        ? colors.accent
        : AppColors.gradientBottom;
    final corners = BorderRadius.circular(settingsRadius);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.space1,
              AppSpacing.half,
              AppSpacing.space1,
              AppSpacing.space1,
            ),
            child: Semantics(
              header: true,
              child: Row(
                children: [
                  Container(
                    width: 15,
                    height: 3,
                    decoration: BoxDecoration(
                      color: dark || colors.highContrast
                          ? accent
                          : AppColors.gradientMid,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.space1),
                  Expanded(
                    child: Text(
                      title!.replaceAll('i', 'İ').toUpperCase(),
                      style: AppTextStyles.label.copyWith(
                        color: accent,
                        letterSpacing: .9,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: corners,
            boxShadow: [
              BoxShadow(
                color: dark
                    ? AppColors.darkVoid.withValues(alpha: .25)
                    : AppColors.gradientBottom.withValues(alpha: .064),
                blurRadius: 20,
                spreadRadius: -5,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Material(
            color: colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: corners,
              side: BorderSide(
                color: colors.highContrast
                    ? colors.border
                    : dark
                    ? colors.hairline
                    : AppColors.onBrand.withValues(alpha: .8),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      thickness: colors.highContrast ? 1 : .8,
                      indent: index ? 58 : AppSpacing.space2,
                      endIndent: index ? 0 : AppSpacing.space2,
                      color: dark || colors.highContrast
                          ? colors.hairline
                          : colors.hairline.withValues(alpha: .72),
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
              AppSpacing.space1,
              AppSpacing.space1,
              AppSpacing.space1,
              0,
            ),
            child: Text(
              footnote!,
              style: AppTextStyles.bodySmall.copyWith(
                color: colors.textSecondary,
                height: 1.4,
              ),
            ),
          ),
      ],
    );
  }
}

class SettingsRow extends StatelessWidget {
  const SettingsRow({
    required this.label,
    this.onTap,
    this.icon,
    this.leading,
    this.tint,
    this.subtitle,
    this.value,
    this.selected,
    super.key,
  }) : assert(
         icon == null || leading == null,
         'Provide only one leading visual.',
       );

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Widget? leading;
  final Color? tint;
  final String? subtitle;
  final String? value;
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final checked = selected ?? false;
    final secondary = AppTextStyles.bodySmall.copyWith(
      color: colors.textSecondary,
      height: 1.4,
      letterSpacing: -.2,
    );
    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        selected: selected,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space2,
              vertical: AppSpacing.space1 + 2,
            ),
            child: Row(
              children: [
                if (leading != null || icon != null) ...[
                  if (leading != null)
                    ExcludeSemantics(child: leading)
                  else if (tint != null)
                    SettingsCategoryIcon(icon: icon!, tint: tint!)
                  else
                    Icon(icon, size: 20, color: colors.textSecondary),
                  const SizedBox(width: AppSpacing.space1 + AppSpacing.half),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Values drop below the label instead of consuming all the
                      // available width on a small phone or at large text sizes.
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpacing.space1,
                        runSpacing: 2,
                        children: [
                          Text(
                            label,
                            style: AppTextStyles.body
                                .weighted(FontWeight.w600)
                                .copyWith(
                                  color: colors.textPrimary,
                                  height: 1.35,
                                  letterSpacing: -.35,
                                ),
                          ),
                          if (value != null) Text(value!, style: secondary),
                        ],
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(subtitle!, style: secondary),
                      ],
                    ],
                  ),
                ),
                if ((onTap != null && selected == null) || checked) ...[
                  const SizedBox(width: AppSpacing.space1),
                  Icon(
                    checked ? AppIcons.fieldValid : AppIcons.forward,
                    size: checked ? 20 : 17,
                    color: checked ? colors.accent : colors.textTertiary,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
