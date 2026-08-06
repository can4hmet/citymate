import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/features/showcase/presentation/showcase_category.dart';
import 'package:citymate/features/showcase/presentation/widgets/city_boundary_header.dart';
import 'package:citymate/features/showcase/presentation/widgets/showcase_legend_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:go_router/go_router.dart';

/// Entry surface for this increment's concrete deliverable: a design-system
/// showcase proving the tokens, theming, and reusable components all work
/// together end to end (see CLAUDE.md §1.6 "bitti tanımı" mapping in the
/// increment plan). Not a real product screen.
///
/// Laid out as a map legend rather than a card grid: a [CityBoundaryHeader]
/// states the product's thesis once, loudly, and everything under it is a
/// quiet indexed list of specimens. §1.2 calls out repeated identical cards
/// and icon+title tiles as the tells of templated work, so neither is used.
class ShowcaseHomeScreen extends ConsumerWidget {
  const ShowcaseHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeControllerProvider);
    final reducedMotion = context.reducedMotion;
    final colors = context.colors;
    const categories = ShowcaseCategory.values;

    final list = ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: categories.length + 2,
      itemBuilder: (context, index) {
        if (index == 0) return const CityBoundaryHeader();
        if (index == categories.length + 1) {
          return _LegendFooter(count: categories.length);
        }

        final position = index - 1;
        final category = categories[position];
        final row = ShowcaseLegendRow(
          category: category,
          isFirst: position == 0,
          isLast: position == categories.length - 1,
          onTap: () =>
              context.push(AppRoutes.showcaseDetailPath(category.slug)),
        );

        if (reducedMotion) return row;

        return AnimationConfiguration.staggeredList(
          position: position,
          duration: const Duration(milliseconds: 320),
          child: SlideAnimation(
            horizontalOffset: 24,
            child: FadeInAnimation(child: row),
          ),
        );
      },
    );

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.voidColor,
        title: const Text('Tasarım Sistemi'),
        actions: [
          IconButton(
            tooltip: 'Temayı değiştir',
            icon: Icon(_themeIconFor(themeMode)),
            onPressed: () =>
                ref.read(themeModeControllerProvider.notifier).cycle(),
          ),
        ],
      ),
      body: reducedMotion ? list : AnimationLimiter(child: list),
    );
  }

  IconData _themeIconFor(ThemeMode mode) => switch (mode) {
    ThemeMode.dark => AppIcons.themeDark,
    ThemeMode.light => AppIcons.themeLight,
    ThemeMode.system => AppIcons.themeSystem,
  };
}

/// Closes the line the way a legend closes: a terminus tick and the count
/// of what was listed.
class _LegendFooter extends StatelessWidget {
  const _LegendFooter({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space2,
        0,
        AppSpacing.space2,
        AppSpacing.space4,
      ),
      child: Row(
        children: [
          Container(width: 12, height: 1.5, color: colors.border),
          const SizedBox(width: AppSpacing.space1),
          Text(
            '$count BÖLÜM · HAT SONU',
            style: context.typography.labelSmall.copyWith(
              color: colors.textTertiary,
              letterSpacing: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
