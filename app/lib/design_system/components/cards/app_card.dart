import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:flutter/material.dart';

/// How a card sits on the page.
enum AppCardTone {
  /// The default: a plain surface. White in light mode, a lifted navy in
  /// dark. Almost every card is this.
  plain,

  /// The one emphasised block on a screen — filled with the brand and
  /// carrying `onBrand` content. Use it once per screen, for the single
  /// most important thing. A second one on the same screen means neither
  /// is emphasised.
  emphasis,

  /// A recessed well: quieter than the page, for inert grouped content.
  muted,
}

/// The single card surface.
///
/// Corners are large and the shadow is barely there. The reference
/// direction gets its calm from that combination — a wide radius plus a
/// shadow you cannot quite see reads as a sheet of paper resting on the
/// page, whereas a tight radius plus a visible drop shadow reads as a
/// widget floating over it.
///
/// There is no accent-bar option any more. A previous version of this
/// component could paint a coloured stripe along its top edge, which was
/// decoration wearing the costume of information: the stripe never told
/// you anything the card did not already say.
class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    super.key,
    this.tone = AppCardTone.plain,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.space3),
    this.large = false,
  });

  final Widget child;
  final AppCardTone tone;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  /// Uses the larger radius, for hero and full-bleed cards.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(
      large ? AppRadii.cardLarge : AppRadii.card,
    );

    final fill = switch (tone) {
      AppCardTone.plain => colors.surface,
      AppCardTone.emphasis => colors.brand,
      AppCardTone.muted => colors.surfaceMuted,
    };

    final decoration = BoxDecoration(
      color: fill,
      borderRadius: radius,
      // In dark mode a shadow is invisible, so separation comes from a
      // hairline instead. In light mode the shadow does the work and a
      // border would only add noise.
      border: isDark && tone == AppCardTone.plain
          ? Border.all(color: colors.hairline)
          : null,
      boxShadow: isDark || tone != AppCardTone.plain
          ? null
          : [
              BoxShadow(
                color: colors.textPrimary.withValues(alpha: 0.05),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
    );

    // Content on an emphasis card must flip to onBrand, and doing it here
    // means callers never have to remember.
    final content = tone == AppCardTone.emphasis
        ? DefaultTextStyle.merge(
            style: TextStyle(color: colors.onBrand),
            child: IconTheme.merge(
              data: IconThemeData(color: colors.onBrand),
              child: child,
            ),
          )
        : child;

    final body = Padding(padding: padding, child: content);

    if (onTap == null) {
      return DecoratedBox(decoration: decoration, child: body);
    }

    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: DecoratedBox(decoration: decoration, child: body),
      ),
    );
  }
}
