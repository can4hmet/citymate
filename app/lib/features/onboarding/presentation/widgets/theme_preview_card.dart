import 'package:citymate/core/theme/app_color_scheme.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';

/// A selectable miniature of what the app looks like in one theme.
///
/// Three radio buttons labelled "Açık / Koyu / Sistem" would answer the
/// question in a quarter of the space, and would be the wrong control:
/// this is the one setting where the label is a worse description of the
/// outcome than the outcome itself. So each option paints an actual
/// fragment of the product — the map ground, a pin, a business card — in
/// the real palette that option would apply, using the same
/// [AppColorScheme] the app builds its themes from. Nothing here is a
/// hand-picked preview colour; change a token and the preview changes.
///
/// The "system" option is the one case that cannot be shown in a single
/// palette, so it is painted as both, split down a diagonal.
class ThemePreviewCard extends StatelessWidget {
  const ThemePreviewCard({
    required this.mode,
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final ThemeMode mode;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadii.card),
                border: Border.all(
                  color: selected ? colors.accent : colors.border,
                  width: selected ? 2 : 1,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.control),
                child: AspectRatio(
                  // A phone's proportion, near enough. At 0.62 these
                  // read as squat tiles and left the page half empty;
                  // the preview is meant to look like the thing it is
                  // previewing.
                  aspectRatio: 0.48,
                  child: CustomPaint(painter: _MiniAppPainter(mode)),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.space1),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // The tick is what carries "selected" for anyone who
                // cannot separate the two border colours; the border alone
                // would make selection a colour-only signal.
                Icon(
                  selected ? AppIcons.fieldValid : AppIcons.ruleUnmet,
                  size: 16,
                  color: selected ? colors.accent : colors.textTertiary,
                ),
                const SizedBox(width: AppSpacing.half),
                Flexible(
                  child: Text(
                    label,
                    style: AppTextStyles.bodySmall
                        .weighted(
                          selected ? FontWeight.w800 : FontWeight.w500,
                        )
                        .copyWith(
                          color: selected
                              ? colors.textPrimary
                              : colors.textSecondary,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Paints a stylised CityMate screen: brand band, map ground with two
/// category pins and a transit line, then a card and two text rules.
class _MiniAppPainter extends CustomPainter {
  const _MiniAppPainter(this.mode);

  final ThemeMode mode;

  @override
  void paint(Canvas canvas, Size size) {
    switch (mode) {
      case ThemeMode.light:
        _paintOne(canvas, size, AppColorScheme.light());
      case ThemeMode.dark:
        _paintOne(canvas, size, AppColorScheme.dark());
      case ThemeMode.system:
        // Both, split on the diagonal. Clipped rather than drawn as two
        // half-size previews so the split reads as one screen showing two
        // faces, which is what "follow the system" actually means.
        canvas
          ..save()
          ..clipPath(
            Path()
              ..moveTo(0, 0)
              ..lineTo(size.width, 0)
              ..lineTo(0, size.height)
              ..close(),
          );
        _paintOne(canvas, size, AppColorScheme.light());
        canvas
          ..restore()
          ..save()
          ..clipPath(
            Path()
              ..moveTo(size.width, 0)
              ..lineTo(size.width, size.height)
              ..lineTo(0, size.height)
              ..close(),
          );
        _paintOne(canvas, size, AppColorScheme.dark());
        canvas.restore();
    }
  }

  void _paintOne(Canvas canvas, Size size, AppColorScheme c) {
    final w = size.width;
    final h = size.height;

    // **Two units, not one.** The drawing was laid out in width-units on
    // both axes, so it occupied a fixed square-ish region and left the
    // rest of a phone-shaped frame empty — a preview of a phone with
    // nothing on the bottom half of its screen. Horizontal positions and
    // every radius still come from the width (so pins stay round and
    // strokes stay even); vertical positions are fractions of the frame,
    // so the composition fills whatever proportion the card is given.
    final unit = w / 100;
    double y(double f) => h * f;
    Paint fill(Color color) => Paint()..color = color;
    RRect box(double x, double top, double bw, double bottom, double r) =>
        RRect.fromRectAndRadius(
          Rect.fromLTRB(x * unit, y(top), (x + bw) * unit, y(bottom)),
          Radius.circular(r * unit),
        );

    canvas
      // Page ground.
      ..drawRect(Offset.zero & size, fill(c.background))
      // Map area, inset like the real map sits under the search bar.
      ..drawRRect(box(6, 0.05, 88, 0.66, 6), fill(c.surface))
      ..drawRRect(box(6, 0.05, 88, 0.66, 6), fill(c.voidColor))
      // A transit line crossing the map ground.
      ..drawPath(
        Path()
          ..moveTo(10 * unit, y(0.48))
          ..cubicTo(34 * unit, y(0.32), 52 * unit, y(0.56), 90 * unit, y(0.30)),
        Paint()
          ..color = c.transit.metro
          ..strokeWidth = 2.4 * unit
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );

    // Two category pins — the product's own colour vocabulary, so the
    // preview also shows how the category palette reads on this ground.
    _pin(canvas, Offset(32 * unit, y(0.27)), 5.2 * unit, c.categories.cafe, c);
    _pin(
      canvas,
      Offset(66 * unit, y(0.42)),
      5.2 * unit,
      c.categories.pharmacy,
      c,
    );

    // The business card that rises over the map.
    canvas
      ..drawRRect(box(12, 0.48, 76, 0.64, 5), fill(c.surface))
      ..drawRRect(box(17, 0.52, 24, 0.545, 2), fill(c.textPrimary))
      ..drawRRect(box(17, 0.575, 40, 0.594, 1.5), fill(c.textTertiary))
      // Two list rows under the map, so the band between the map and the
      // bar is the screen's list view rather than blank ground.
      ..drawRRect(box(6, 0.70, 88, 0.755, 4), fill(c.surface))
      ..drawRRect(box(11, 0.715, 30, 0.734, 1.5), fill(c.textSecondary))
      ..drawRRect(box(6, 0.775, 88, 0.83, 4), fill(c.surface))
      ..drawRRect(box(11, 0.79, 22, 0.809, 1.5), fill(c.textSecondary))
      // Bottom bar with the brand pill.
      ..drawRRect(box(6, 0.86, 40, 0.92, 3.5), fill(c.brand))
      ..drawRRect(box(52, 0.86, 42, 0.92, 3.5), fill(c.surfaceMuted))
      // Hairline frame so the preview reads as a screen, not a swatch.
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0.5, 0.5, w - 1, h - 1),
          const Radius.circular(2),
        ),
        Paint()
          ..color = c.hairline
          ..style = PaintingStyle.stroke,
      );
  }

  /// The same teardrop with a light rim the map uses, at preview scale.
  void _pin(
    Canvas canvas,
    Offset centre,
    double r,
    Color color,
    AppColorScheme c,
  ) {
    // One silhouette, not an oval with a triangle laid over it — stroking
    // those separately draws the rim straight through the join and the
    // tail ends up looking detached.
    final path = Path.combine(
      PathOperation.union,
      Path()..addOval(Rect.fromCircle(center: centre, radius: r)),
      Path()
        ..moveTo(centre.dx - r * 0.62, centre.dy + r * 0.6)
        ..lineTo(centre.dx, centre.dy + r * 2.1)
        ..lineTo(centre.dx + r * 0.62, centre.dy + r * 0.6)
        ..close(),
    );
    canvas
      ..drawPath(path, Paint()..color = color)
      ..drawPath(
        path,
        Paint()
          ..color = c.surface
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.22,
      );
  }

  @override
  bool shouldRepaint(_MiniAppPainter old) => old.mode != mode;
}
