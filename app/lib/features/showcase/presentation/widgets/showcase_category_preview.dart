import 'package:citymate/core/theme/app_color_scheme.dart';
import 'package:citymate/core/utils/accessible_foreground.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/glass/app_glass_surface.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/features/showcase/presentation/showcase_category.dart';
import 'package:flutter/material.dart';

/// A small, literal preview of what each category's detail screen contains
/// — a row of real color dots for "Renkler", the actual display glyph for
/// "Tipografi", a miniature button for "Butonlar", and so on. Replaces a
/// generic icon-only card face (CLAUDE.md §1.2 explicitly bans "yalnızca
/// ikon + başlık" tiles) with something that shows content, not just names
/// it.
class ShowcaseCategoryPreview extends StatelessWidget {
  const ShowcaseCategoryPreview({required this.category, super.key});

  final ShowcaseCategory category;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // A specimen is coloured by what it *is*: a primary button is brand
    // red, a selected chip is brand red, a sheet edge is the accent.
    final brand = colors.brandPrimary;
    final accent = colors.accentStrong;

    return SizedBox(
      height: 30,
      child: switch (category) {
        ShowcaseCategory.colors => _ColorDots(
          colors: [
            colors.brandPrimary,
            colors.accent,
            colors.premiumGold,
            colors.categories.market,
          ],
        ),
        ShowcaseCategory.typography => _AaGlyph(color: colors.textPrimary),
        ShowcaseCategory.buttons => _MiniButton(color: brand),
        ShowcaseCategory.cardsChips => _MiniChips(
          color: brand,
          colors: colors,
        ),
        ShowcaseCategory.inputs => _MiniField(colors: colors),
        ShowcaseCategory.loadingStates => _MiniSkeletonBars(colors: colors),
        ShowcaseCategory.bottomSheets => Align(
          alignment: Alignment.centerLeft,
          child: _MiniSheetHandle(
            color: accent,
            surface: colors.elevatedSurface,
          ),
        ),
        ShowcaseCategory.icons => _MiniIconRow(color: colors.textSecondary),
        ShowcaseCategory.glass => Align(
          alignment: Alignment.centerLeft,
          child: _MiniGlass(colors: colors, accent: accent),
        ),
      },
    );
  }
}

class _ColorDots extends StatelessWidget {
  const _ColorDots({required this.colors});

  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final color in colors)
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.half + 2),
            child: Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ),
      ],
    );
  }
}

class _AaGlyph extends StatelessWidget {
  const _AaGlyph({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      'Aa',
      style: context.typography.displayLarge.copyWith(
        color: color,
        fontSize: 28,
        height: 1,
      ),
    );
  }
}

class _MiniButton extends StatelessWidget {
  const _MiniButton({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    // No `alignment:` on the Container — setting it makes the Container
    // expand to the incoming constraints, which turned this specimen into
    // a full-width call to action instead of a sample of one.
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        height: 26,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space2),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppRadii.button),
        ),
        // A min-size Row centres the label vertically without the
        // Container's expanding `alignment`.
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Buton',
              style: context.typography.labelSmall.copyWith(
                color: accessibleForegroundFor(color),
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniChips extends StatelessWidget {
  const _MiniChips({required this.color, required this.colors});

  final Color color;
  final AppColorScheme colors;

  @override
  Widget build(BuildContext context) {
    Widget chip(String label, {required bool filled}) => Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space1 + 2),
      alignment: Alignment.center,
      margin: const EdgeInsets.only(right: AppSpacing.half + 2),
      decoration: BoxDecoration(
        color: filled ? color : Colors.transparent,
        border: filled ? null : Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(AppRadii.chip),
      ),
      child: Text(
        label,
        style: context.typography.labelSmall.copyWith(
          color: filled ? accessibleForegroundFor(color) : colors.textSecondary,
          letterSpacing: 0,
        ),
      ),
    );

    return Row(
      children: [chip('Kart', filled: true), chip('Çip', filled: false)],
    );
  }
}

class _MiniField extends StatelessWidget {
  const _MiniField({required this.colors});

  final AppColorScheme colors;

  @override
  Widget build(BuildContext context) {
    // Width-capped so it reads as a specimen of a field rather than an
    // actual full-width input the reader might try to type into.
    return Container(
      height: 26,
      width: 168,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space1 + 2),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.textField),
        border: Border.all(color: colors.border, width: 1.5),
      ),
      child: Text(
        'E-posta',
        style: context.typography.labelSmall.copyWith(
          color: colors.textSecondary,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

class _MiniSkeletonBars extends StatelessWidget {
  const _MiniSkeletonBars({required this.colors});

  final AppColorScheme colors;

  @override
  Widget build(BuildContext context) {
    Widget bar(double widthFactor) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.half),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: widthFactor,
        child: Container(
          height: 7,
          decoration: BoxDecoration(
            color: colors.border,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
    );

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [bar(0.75), bar(0.45)],
    );
  }
}

class _MiniSheetHandle extends StatelessWidget {
  const _MiniSheetHandle({required this.color, required this.surface});

  final Color color;
  final Color surface;

  @override
  Widget build(BuildContext context) {
    // A Border with non-uniform side colors can't be combined with
    // borderRadius (Flutter throws at paint time) — the colored top edge
    // is drawn as its own strip instead of a mixed-color Border.
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppRadii.sheet - 14),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: 168, child: Container(height: 2, color: color)),
          Container(
            height: 28,
            width: 168,
            color: surface,
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: AppSpacing.half),
            child: Container(
              width: 28,
              height: 4,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(AppRadii.chip),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniIconRow extends StatelessWidget {
  const _MiniIconRow({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    const glyphs = [AppIcons.palette, AppIcons.buttons, AppIcons.inputs];
    return Row(
      children: [
        for (final glyph in glyphs)
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.space1),
            child: Icon(glyph, size: 18, color: color),
          ),
      ],
    );
  }
}

/// A pane of glass over a colour field — the smallest honest picture of
/// what the glass surface does.
class _MiniGlass extends StatelessWidget {
  const _MiniGlass({required this.colors, required this.accent});

  final AppColorScheme colors;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 168,
      height: 30,
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                gradient: LinearGradient(
                  colors: [accent, colors.categories.barber],
                ),
              ),
            ),
          ),
          Positioned(
            left: 30,
            top: 5,
            bottom: 5,
            right: 12,
            child: AppGlassSurface(
              borderRadius: BorderRadius.circular(6),
              child: const SizedBox.expand(),
            ),
          ),
        ],
      ),
    );
  }
}
