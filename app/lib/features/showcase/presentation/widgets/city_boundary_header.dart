import 'package:citymate/core/theme/app_color_scheme.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/glass/app_glass_button.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:flutter/material.dart';

/// The showcase's signature moment: CityMate's own thesis, drawn.
///
/// The spec's defining idea is that a chosen city sits alone on dark ground
/// — outside its boundary the map is not dimmed, it is *absent* ("sınırın
/// dışında kalan alanlar karartılmaz, tamamen kaldırılır ... orada harita
/// yoktur"). This header renders exactly that: a closed boundary holding a
/// faintly gridded interior with a few category-coloured pins, surrounded
/// by nothing at all.
///
/// It is the one loud element on the screen; everything below it is a quiet
/// legend. The category colours appear here because here they are literally
/// pins on a map, which is the only thing they are allowed to mean.
///
/// The drawing and the wordmark occupy separate bands rather than being
/// stacked — text laid over the boundary was crossed by the grid and the
/// route line, which read as an accident rather than a composition.
class CityBoundaryHeader extends StatelessWidget {
  const CityBoundaryHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Semantics(
      label:
          'CityMate tasarım sistemi. Boş bir zeminde tek başına duran, '
          'içinde kategori pinleri ve bir metro hattı bulunan şehir sınırı '
          'çizimi.',
      child: ColoredBox(
        color: colors.voidColor,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 152,
              width: double.infinity,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _CityBoundaryPainter(colors),
                      ),
                    ),
                  ),
                  // The only place glass belongs: a control floating over
                  // live map content, where blurring what is behind keeps
                  // the map readable as context. §4 asks for exactly this
                  // pair of toggles.
                  Positioned(
                    right: AppSpacing.space2,
                    top: AppSpacing.space2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        AppGlassButton(
                          label: 'SOKAK',
                          icon: AppIcons.themeDark,
                          selected: true,
                          onPressed: () {},
                        ),
                        const SizedBox(height: AppSpacing.half),
                        AppGlassButton(
                          label: 'UYDU',
                          icon: AppIcons.loadingStates,
                          onPressed: () {},
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.space2,
                AppSpacing.space1,
                AppSpacing.space2,
                AppSpacing.space3,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'CITYMATE · TASARIM SİSTEMİ',
                    style: typography.labelSmall.copyWith(
                      color: colors.accentStrong,
                      letterSpacing: 1.6,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.half),
                  Text(
                    'Sınırın dışında harita yoktur.',
                    style: typography.heading.copyWith(
                      color: colors.textPrimary,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CityBoundaryPainter extends CustomPainter {
  const _CityBoundaryPainter(this.colors);

  final AppColorScheme colors;

  /// An invented but plausible province outline, in normalised space.
  static const List<Offset> _outline = [
    Offset(0.07, 0.46),
    Offset(0.11, 0.24),
    Offset(0.23, 0.13),
    Offset(0.35, 0.21),
    Offset(0.43, 0.09),
    Offset(0.57, 0.13),
    Offset(0.67, 0.06),
    Offset(0.79, 0.17),
    Offset(0.90, 0.27),
    Offset(0.95, 0.45),
    Offset(0.90, 0.62),
    Offset(0.78, 0.70),
    Offset(0.67, 0.65),
    Offset(0.56, 0.77),
    Offset(0.42, 0.81),
    Offset(0.28, 0.73),
    Offset(0.16, 0.63),
  ];

  /// Pins, and which kind of place each one is.
  static const List<(Offset, Color)> _pins = [
    (Offset(0.29, 0.40), AppColors.categoryPharmacy),
    (Offset(0.46, 0.55), AppColors.categoryRestaurant),
    (Offset(0.62, 0.33), AppColors.categoryMarket),
    (Offset(0.75, 0.50), AppColors.categoryCafe),
    (Offset(0.38, 0.62), AppColors.categoryHospital),
  ];

  /// The drawing occupies a compact rect sharing the header's left gutter
  /// rather than stretching across the full width — scaled edge to edge the
  /// outline flattened into a caterpillar instead of reading as a province.
  static Rect drawingRect(Size size) {
    final height = size.height * 0.92;
    final width = (height * 1.5).clamp(0.0, size.width - AppSpacing.space2 * 2);
    return Rect.fromLTWH(
      AppSpacing.space2,
      (size.height - height) / 2,
      width,
      height,
    );
  }

  Path _buildBoundary(Rect rect) {
    final points = [
      for (final p in _outline)
        Offset(rect.left + p.dx * rect.width, rect.top + p.dy * rect.height),
    ];
    Offset midpoint(Offset a, Offset b) => Offset.lerp(a, b, 0.5)!;

    // Smooth the polygon by curving through each vertex between the
    // midpoints of its adjacent edges.
    final start = midpoint(points.last, points.first);
    final path = Path()..moveTo(start.dx, start.dy);
    for (var i = 0; i < points.length; i++) {
      final current = points[i];
      final next = points[(i + 1) % points.length];
      final end = midpoint(current, next);
      path.quadraticBezierTo(current.dx, current.dy, end.dx, end.dy);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = drawingRect(size);
    final boundary = _buildBoundary(rect);

    canvas
      // Interior: barely lighter than the void, so the city reads as lit.
      ..drawRect(Offset.zero & size, Paint()..color = colors.voidColor)
      ..drawPath(boundary, Paint()..color = colors.background)
      // Grid, clipped to the city — a map exists only inside the boundary.
      ..save()
      ..clipPath(boundary);

    final grid = Paint()
      ..color = colors.hairline
      ..strokeWidth = 1;
    const step = 18.0;
    for (var x = rect.left; x < rect.right; x += step) {
      canvas.drawLine(Offset(x, rect.top), Offset(x, rect.bottom), grid);
    }
    for (var y = rect.top; y < rect.bottom; y += step) {
      canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), grid);
    }

    Offset at(double dx, double dy) =>
        Offset(rect.left + dx * rect.width, rect.top + dy * rect.height);

    // A single transit line threading through the city.
    final routeStart = at(0.17, 0.66);
    final route = Path()
      ..moveTo(routeStart.dx, routeStart.dy)
      ..cubicTo(
        at(0.36, 0.46).dx,
        at(0.36, 0.46).dy,
        at(0.52, 0.60).dx,
        at(0.52, 0.60).dy,
        at(0.74, 0.30).dx,
        at(0.74, 0.30).dy,
      );
    canvas
      ..drawPath(
        route,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = AppColors.transitMetro.withValues(alpha: 0.6),
      )
      ..restore()
      // Boundary stroke — a thin line, as the spec describes.
      ..drawPath(
        boundary,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.25
          ..color = colors.accentStrong.withValues(alpha: 0.75),
      );

    // Pins: each a lit point with a soft halo.
    for (final (position, color) in _pins) {
      final centre = at(position.dx, position.dy);
      canvas
        ..drawCircle(centre, 7, Paint()..color = color.withValues(alpha: 0.18))
        ..drawCircle(centre, 2.6, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_CityBoundaryPainter oldDelegate) =>
      oldDelegate.colors != colors;
}
