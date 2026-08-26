import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/components/buttons/app_icon_button.dart';
import 'package:citymate/design_system/components/cards/app_card.dart';
import 'package:citymate/design_system/components/data/app_stat.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/features/showcase/presentation/showcase_category.dart';
import 'package:citymate/features/showcase/presentation/widgets/city_boundary_header.dart';
import 'package:citymate/features/showcase/presentation/widgets/showcase_section_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:go_router/go_router.dart';

/// Entry surface for the design system: one emphasis card, a row of
/// figures, a shortcut rail, then the full index.
///
/// The shape is borrowed deliberately. A screen reads as calm when it has
/// exactly one loud element and everything else is set in the same quiet
/// neutral, distinguished by size and space instead of hue. That is the
/// whole trick, and it is why this screen has no accent colour anywhere —
/// the only colours on it are the pins inside the drawing, where a colour
/// is the datum.
class ShowcaseHomeScreen extends ConsumerWidget {
  const ShowcaseHomeScreen({super.key});

  /// The four sections worth a shortcut. The rest live in the index below.
  static const List<ShowcaseCategory> _shortcuts = [
    ShowcaseCategory.colors,
    ShowcaseCategory.typography,
    ShowcaseCategory.buttons,
    ShowcaseCategory.glass,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeControllerProvider);
    final colors = context.colors;
    final typography = context.typography;
    final reducedMotion = context.reducedMotion;
    const categories = ShowcaseCategory.values;

    void open(ShowcaseCategory category) =>
        context.push(AppRoutes.showcaseDetailPath(category.slug));

    final blocks = <Widget>[
      const CityBoundaryHeader(),
      const SizedBox(height: AppSpacing.space2),
      AppCard(
        child: AppStatRow(
          stats: [
            AppStat(label: 'Bölüm', value: '${categories.length}'),
            const AppStat(label: 'Tema', value: '2'),
            const AppStat(label: 'Vurgu rengi', value: '1'),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.space2),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'HIZLI ERİŞİM',
              style: typography.labelSmall.copyWith(
                color: colors.textTertiary,
                letterSpacing: 0.9,
              ),
            ),
            const SizedBox(height: AppSpacing.space2),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final category in _shortcuts)
                  AppIconButton(
                    icon: category.icon,
                    semanticLabel: category.title,
                    caption: category.title,
                    onPressed: () => open(category),
                  ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.space2),
      AppCard(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space3),
        child: Column(
          children: [
            for (var i = 0; i < categories.length; i++) ...[
              if (i > 0) Divider(height: 1, color: colors.hairline),
              ShowcaseSectionRow(
                category: categories[i],
                onTap: () => open(categories[i]),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.space4),
    ];

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: const Text('Tasarım Sistemi'),
        actions: [
          // The account route is guarded. Reaching it as a guest is what
          // exercises the sign-in detour and the return-to-intent path,
          // so this is the entry point for that whole flow.
          IconButton(
            tooltip: 'Hesabım',
            icon: const Icon(AppIcons.person),
            onPressed: () => context.push(AppRoutes.settings),
          ),
          IconButton(
            tooltip: 'Temayı değiştir',
            icon: Icon(_themeIconFor(themeMode)),
            onPressed: () =>
                ref.read(themeModeControllerProvider.notifier).cycle(),
          ),
          const SizedBox(width: AppSpacing.space1),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.space2,
          AppSpacing.space1,
          AppSpacing.space2,
          0,
        ),
        itemCount: blocks.length,
        itemBuilder: (context, index) {
          if (reducedMotion) return blocks[index];
          return AnimationConfiguration.staggeredList(
            position: index,
            duration: const Duration(milliseconds: 300),
            child: SlideAnimation(
              verticalOffset: 16,
              child: FadeInAnimation(child: blocks[index]),
            ),
          );
        },
      ),
    );
  }

  IconData _themeIconFor(ThemeMode mode) => switch (mode) {
    ThemeMode.dark => AppIcons.themeDark,
    ThemeMode.light => AppIcons.themeLight,
    ThemeMode.system => AppIcons.themeSystem,
  };
}
