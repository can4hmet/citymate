import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/showcase/presentation/showcase_category.dart';
import 'package:flutter/material.dart';

/// One row of the section index: a glyph, what it is, and a chevron.
///
/// An earlier version drew a coloured transit line down the left with a
/// station ring per row. It was a nice conceit and it was too much — the
/// rail competed with the content and the whole screen ended up busier
/// than the thing it was documenting. A row of rows, parted by the
/// quietest rule in the palette, says the same thing and gets out of the
/// way.
class ShowcaseSectionRow extends StatelessWidget {
  const ShowcaseSectionRow({
    required this.category,
    required this.onTap,
    super.key,
  });

  final ShowcaseCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Semantics(
      button: true,
      label: '${category.title}. ${category.hint}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.small),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.space2),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppRadii.small),
                ),
                child: Hero(
                  tag: category.heroTag,
                  child: Icon(
                    category.icon,
                    size: 18,
                    color: colors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.space2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.title,
                      style: typography.body
                          .weighted(FontWeight.w700)
                          .copyWith(color: colors.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      category.hint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.space1),
              Icon(
                // Lucide, not Material: §10 asks for one icon set with a
                // single stroke weight, and Material's chevron is visibly
                // heavier next to the Lucide icon at the row's other end.
                AppIcons.forward,
                size: 20,
                color: colors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
