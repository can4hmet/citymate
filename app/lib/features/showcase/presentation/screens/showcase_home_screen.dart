import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/features/showcase/presentation/showcase_category.dart';
import 'package:citymate/features/showcase/presentation/widgets/showcase_category_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:go_router/go_router.dart';

/// Entry surface for this increment's concrete deliverable: a design-system
/// showcase proving the tokens, theming, and reusable components all work
/// together end to end (see CLAUDE.md §1.6 "bitti tanımı" mapping in the
/// increment plan). Not a real product screen.
class ShowcaseHomeScreen extends ConsumerWidget {
  const ShowcaseHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeControllerProvider);
    final reducedMotion = context.reducedMotion;

    final grid = GridView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space2,
        AppSpacing.space1,
        AppSpacing.space2,
        AppSpacing.space2,
      ),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: AppSpacing.space2,
        crossAxisSpacing: AppSpacing.space2,
        childAspectRatio: 0.74,
      ),
      itemCount: ShowcaseCategory.values.length,
      itemBuilder: (context, index) {
        final category = ShowcaseCategory.values[index];
        final card = ShowcaseCategoryCard(
          category: category,
          onTap: () =>
              context.push(AppRoutes.showcaseDetailPath(category.slug)),
        );

        if (reducedMotion) return card;

        return AnimationConfiguration.staggeredGrid(
          position: index,
          columnCount: 2,
          duration: const Duration(milliseconds: 375),
          child: ScaleAnimation(
            scale: 0.9,
            child: FadeInAnimation(child: card),
          ),
        );
      },
    );

    return Scaffold(
      appBar: AppBar(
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
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.space2,
              AppSpacing.space1,
              AppSpacing.space2,
              0,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Renk, tipografi ve bileşenlerin canlı kütüphanesi',
                style: context.typography.bodySmall.copyWith(
                  color: context.colors.textSecondary,
                ),
              ),
            ),
          ),
          Expanded(
            child: reducedMotion ? grid : AnimationLimiter(child: grid),
          ),
        ],
      ),
    );
  }

  IconData _themeIconFor(ThemeMode mode) => switch (mode) {
    ThemeMode.dark => AppIcons.themeDark,
    ThemeMode.light => AppIcons.themeLight,
    ThemeMode.system => AppIcons.themeSystem,
  };
}
