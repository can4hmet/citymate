import 'package:citymate/core/theme/app_color_scheme.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/features/showcase/presentation/showcase_category.dart';
import 'package:citymate/features/showcase/presentation/widgets/showcase_category_preview.dart';
import 'package:flutter/material.dart';

/// One entry in the showcase index, laid out as a map legend: what the
/// thing looks like, then what it is called.
///
/// The rail down the left is drawn the way CityMate draws a transit line —
/// a thin line with a station at each stop (CLAUDE.md §10: "Hat çizgisi:
/// ulaşım türü renginde, duraklar hat üzerinde küçük noktalarla
/// işaretli"). Reading the design system is a route through it, so the
/// sections are stops. This replaces a grid of identical rounded cards,
/// which §1.2 names as a tell of templated work.
///
/// The station is a real widget rather than paint so it can carry the
/// [Hero] that morphs into the detail screen's marker — the rehearsal for
/// the pin→profile shared-element transition §1.5 asks for.
class ShowcaseLegendRow extends StatelessWidget {
  const ShowcaseLegendRow({
    required this.category,
    required this.onTap,
    required this.isFirst,
    required this.isLast,
    super.key,
  });

  final ShowcaseCategory category;
  final VoidCallback onTap;
  final bool isFirst;
  final bool isLast;

  static const double railWidth = 46;
  static const double _stationCentre = 22;
  static const double stationDiameter = 28;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Semantics(
      button: true,
      label: '${category.title}. ${category.hint}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: railWidth,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _RailPainter(
                            colors: colors,
                            isFirst: isFirst,
                            isLast: isLast,
                            stationCentre: _stationCentre,
                            stationRadius: stationDiameter / 2,
                          ),
                        ),
                      ),
                      Positioned(
                        left: railWidth / 2 - stationDiameter / 2,
                        top: _stationCentre - stationDiameter / 2,
                        child: _Station(category: category, colors: colors),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.space1,
                      AppSpacing.half,
                      0,
                      AppSpacing.space3,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                category.title,
                                style: typography.heading.copyWith(
                                  color: colors.textPrimary,
                                  fontSize: 17,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.chevron_right,
                              size: 18,
                              color: colors.textTertiary,
                            ),
                            const SizedBox(width: AppSpacing.space2),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          category.hint,
                          style: typography.bodySmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.space2),
                        ShowcaseCategoryPreview(category: category),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The stop marker: a ring on the line holding the section's glyph.
class _Station extends StatelessWidget {
  const _Station({required this.category, required this.colors});

  final ShowcaseCategory category;
  final AppColorScheme colors;

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: category.heroTag,
      child: Container(
        width: ShowcaseLegendRow.stationDiameter,
        height: ShowcaseLegendRow.stationDiameter,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.background,
          shape: BoxShape.circle,
          border: Border.all(color: colors.accentStrong, width: 1.5),
        ),
        child: Icon(category.icon, size: 14, color: colors.accentStrong),
      ),
    );
  }
}

/// Draws one section of the rail. Deliberately a single colour for the
/// whole list: a transit line is one line, and giving every stop its own
/// hue would put back the rainbow of chrome colours this redesign set out
/// to remove. Category colour lives in the specimens, where it means
/// something.
class _RailPainter extends CustomPainter {
  const _RailPainter({
    required this.colors,
    required this.isFirst,
    required this.isLast,
    required this.stationCentre,
    required this.stationRadius,
  });

  final AppColorScheme colors;
  final bool isFirst;
  final bool isLast;
  final double stationCentre;
  final double stationRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final line = Paint()
      ..color = colors.border
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    // The line runs continuously through the list, but stops at the first
    // and last stations rather than dangling past the ends of the route.
    if (!isFirst) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, stationCentre - stationRadius),
        line,
      );
    }
    if (!isLast) {
      canvas.drawLine(
        Offset(x, stationCentre + stationRadius),
        Offset(x, size.height),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(_RailPainter oldDelegate) =>
      oldDelegate.colors != colors ||
      oldDelegate.isFirst != isFirst ||
      oldDelegate.isLast != isLast;
}
