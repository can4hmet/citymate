import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/cards/app_card.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:flutter/material.dart';

/// The showcase's signature: CityMate's own thesis, drawn.
///
/// The spec's defining idea is that a chosen city sits alone on empty
/// ground — outside its boundary the map is not dimmed, it is *absent*
/// ("sınırın dışında kalan alanlar karartılmaz, tamamen kaldırılır ...
/// orada harita yoktur"). This draws exactly that: a closed boundary
/// holding a faintly gridded interior with a few pins, and nothing at all
/// around it.
///
/// It lives inside the one emphasis card on the screen. That card is the
/// only filled block in either theme — deep navy on the pale ground, pale
/// on the navy ground — so the drawing inherits its inversion for free and
/// the screen keeps exactly one loud element.
class CityBoundaryHeader extends StatelessWidget {
  const CityBoundaryHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return AppCard(
      tone: AppCardTone.emphasis,
      large: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'TASARIM SİSTEMİ',
            style: typography.labelSmall.copyWith(
              color: colors.onBrand.withValues(alpha: 0.65),
              letterSpacing: 1.6,
            ),
          ),
          const SizedBox(height: AppSpacing.space1),
          Text(
            'Sınırın dışında\nharita yoktur.',
            style: typography.headingLarge.copyWith(
              color: colors.onBrand,
              height: 1.15,
            ),
          ),
          const SizedBox(height: AppSpacing.space3),
          Semantics(
            label:
                'Boş bir zeminde tek başına duran, içinde kategori pinleri '
                've bir metro hattı bulunan şehir sınırı çizimi.',
            child: SizedBox(
              height: 132,
              width: double.infinity,
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _CityBoundaryPainter(
                    ground: colors.brand,
                    interior: Color.lerp(colors.brand, colors.onBrand, 0.08)!,
                    stroke: colors.onBrand.withValues(alpha: 0.55),
                    grid: colors.onBrand.withValues(alpha: 0.10),
                    route: colors.onBrand.withValues(alpha: 0.35),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CityBoundaryPainter extends CustomPainter {
  const _CityBoundaryPainter({
    required this.ground,
    required this.interior,
    required this.stroke,
    required this.grid,
    required this.route,
  });

  final Color ground;
  final Color interior;
  final Color stroke;
  final Color grid;
  final Color route;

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

  /// Pins, and which kind of place each one is. These are the only colours
  /// on the screen, and they are here because on a map a pin's colour is
  /// its meaning.
  static const List<(Offset, Color)> _pins = [
    (Offset(0.29, 0.40), AppColors.categoryPharmacy),
    (Offset(0.46, 0.55), AppColors.categoryRestaurant),
    (Offset(0.62, 0.33), AppColors.categoryMarket),
    (Offset(0.75, 0.50), AppColors.categoryCafe),
    (Offset(0.38, 0.62), AppColors.categoryHospital),
  ];

  static Rect _drawingRect(Size size) {
    final height = size.height * 0.96;
    final width = (height * 1.7).clamp(0.0, size.width);
    return Rect.fromLTWH(0, (size.height - height) / 2, width, height);
  }

  Path _buildBoundary(Rect rect) {
    final points = [
      for (final p in _outline)
        Offset(rect.left + p.dx * rect.width, rect.top + p.dy * rect.height),
    ];
    Offset midpoint(Offset a, Offset b) => Offset.lerp(a, b, 0.5)!;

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
    final rect = _drawingRect(size);
    final boundary = _buildBoundary(rect);

    canvas
      ..drawRect(Offset.zero & size, Paint()..color = ground)
      ..drawPath(boundary, Paint()..color = interior)
      ..save()
      ..clipPath(boundary);

    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    const step = 18.0;
    for (var x = rect.left; x < rect.right; x += step) {
      canvas.drawLine(Offset(x, rect.top), Offset(x, rect.bottom), gridPaint);
    }
    for (var y = rect.top; y < rect.bottom; y += step) {
      canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), gridPaint);
    }

    Offset at(double dx, double dy) =>
        Offset(rect.left + dx * rect.width, rect.top + dy * rect.height);

    final start = at(0.17, 0.66);
    final path = Path()
      ..moveTo(start.dx, start.dy)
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
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = route,
      )
      ..restore()
      ..drawPath(
        boundary,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.25
          ..color = stroke,
      );

    for (final (position, color) in _pins) {
      final centre = at(position.dx, position.dy);
      canvas
        ..drawCircle(centre, 7, Paint()..color = color.withValues(alpha: 0.22))
        ..drawCircle(centre, 2.6, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_CityBoundaryPainter old) =>
      old.ground != ground ||
      old.interior != interior ||
      old.stroke != stroke ||
      old.grid != grid ||
      old.route != route;
}
