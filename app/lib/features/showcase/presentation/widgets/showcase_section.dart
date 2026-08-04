import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/features/showcase/presentation/screens/showcase_detail_screen.dart'
    show ShowcaseDetailScreen;
import 'package:flutter/material.dart';

/// Shared layout for one category's demo content on
/// [ShowcaseDetailScreen] — a heading, a short explanation of what's being
/// proven, and the live demo widgets themselves.
class ShowcaseSection extends StatelessWidget {
  const ShowcaseSection({
    required this.title,
    required this.children,
    super.key,
    this.description,
  });

  final String title;
  final String? description;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: typography.heading.copyWith(color: colors.textPrimary),
        ),
        if (description != null) ...[
          const SizedBox(height: AppSpacing.half),
          Text(
            description!,
            style: typography.bodySmall.copyWith(color: colors.textSecondary),
          ),
        ],
        const SizedBox(height: AppSpacing.space3),
        ...children,
      ],
    );
  }
}
