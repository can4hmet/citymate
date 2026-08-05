import 'package:citymate/core/utils/accessible_foreground.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/cards/app_card.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/features/showcase/presentation/screens/showcase_detail_screen.dart'
    show ShowcaseDetailScreen;
import 'package:citymate/features/showcase/presentation/showcase_category.dart';
import 'package:citymate/features/showcase/presentation/widgets/showcase_category_preview.dart';
import 'package:flutter/material.dart';

/// One entry in the showcase grid. Wraps its icon in a [Hero] so tapping it
/// morphs into the matching icon on [ShowcaseDetailScreen] — a rehearsal
/// for the pin→profile shared-element transition the spec calls out as a
/// signature interaction (CLAUDE.md §1.5), not a real product screen.
///
/// Deliberately not an icon+title tile (CLAUDE.md §1.2 bans exactly that
/// pattern): a colored badge gives the icon depth, a one-line hint says
/// what's inside, and [ShowcaseCategoryPreview] shows a literal miniature
/// of the category's own content instead of leaving the card face empty.
class ShowcaseCategoryCard extends StatelessWidget {
  const ShowcaseCategoryCard({
    required this.category,
    required this.onTap,
    super.key,
  });

  final ShowcaseCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final accent = category.accentColor;

    return AppCard(
      onTap: onTap,
      accentColor: accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
            child: Hero(
              tag: category.heroTag,
              child: Icon(
                category.icon,
                color: accessibleForegroundFor(accent),
                size: 20,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.space1),
          Text(
            category.title,
            style: context.typography.heading.copyWith(
              color: colors.textPrimary,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: AppSpacing.half),
          Text(
            category.hint,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.typography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.space2),
          ShowcaseCategoryPreview(category: category),
        ],
      ),
    );
  }
}
