import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/cards/app_card.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/features/showcase/presentation/screens/showcase_detail_screen.dart'
    show ShowcaseDetailScreen;
import 'package:citymate/features/showcase/presentation/showcase_category.dart';
import 'package:flutter/material.dart';

/// One entry in the showcase grid. Wraps its icon in a [Hero] so tapping it
/// morphs into the matching icon on [ShowcaseDetailScreen] — a rehearsal
/// for the pin→profile shared-element transition the spec calls out as a
/// signature interaction (CLAUDE.md §1.5), not a real product screen.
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

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Hero(
            tag: category.heroTag,
            child: Icon(category.icon, color: colors.accent, size: 28),
          ),
          const SizedBox(height: AppSpacing.space2),
          Text(
            category.title,
            style: context.typography.heading.copyWith(
              color: colors.textPrimary,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}
