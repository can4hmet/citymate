import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter/material.dart';

/// A folded street map with the CityMate mark on its destination pin.
/// The artwork is static and scales independently of the title.
class PremiumMap extends StatelessWidget {
  const PremiumMap({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: AspectRatio(
          aspectRatio: 168 / 144,
          child: CustomPaint(
            painter: _FoldedMap(dark: dark, gold: context.colors.premiumGold),
            child: Center(
              child: FractionallySizedBox(
                widthFactor: 32 / 168,
                child: FractionalTranslation(
                  translation: const Offset(18 / 32, -40 / 32),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Image.asset(
                      'assets/brand/mark_mono.png',
                      color: AppColors.lightTextPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FoldedMap extends CustomPainter {
  const _FoldedMap({required this.dark, required this.gold});
  final bool dark;
  final Color gold;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 168, size.height / 144);
    final paper = dark ? AppColors.darkBorder : AppColors.lightBackground;
    final ink = dark ? AppColors.lightSurface : AppColors.gradientBottom;
    final route = dark ? AppColors.gradientTop : AppColors.gradientBottom;
    final edge = Path()
      ..addPolygon(const [
        Offset(20, 58),
        Offset(66, 43),
        Offset(108, 57),
        Offset(149, 44),
        Offset(164, 118),
        Offset(111, 134),
        Offset(58, 118),
        Offset(4, 134),
      ], true);
    final paint = Paint();
    canvas
      ..drawShadow(edge, AppColors.darkVoid.withValues(alpha: .6), 5, false)
      ..drawPath(edge, paint..color = paper)
      ..save()
      ..clipPath(edge);
    final water = Path()
      ..moveTo(0, 102)
      ..cubicTo(31, 86, 22, 128, 61, 109)
      ..cubicTo(81, 99, 107, 131, 129, 102)
      ..quadraticBezierTo(141, 88, 168, 97)
      ..lineTo(168, 144)
      ..lineTo(0, 144)
      ..close();
    canvas
      ..drawPath(
        water,
        paint..color = AppColors.gradientTop.withValues(alpha: .68),
      )
      ..save()
      ..clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(const Rect.fromLTWH(0, 0, 168, 144))
          ..addPath(water, Offset.zero),
      );
    final roads = Path();
    for (var i = 0; i < 12; i++) {
      final x = i * 16.0;
      roads
        ..moveTo(x, 37)
        ..lineTo(x - 32, 132);
    }
    for (var i = 0; i < 7; i++) {
      final y = i * 14.0 + 47;
      roads
        ..moveTo(0, y + 10)
        ..lineTo(61, y - 10)
        ..lineTo(111, y + 6)
        ..lineTo(168, y - 12);
    }
    canvas.drawPath(
      roads,
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = ink.withValues(alpha: .18),
    );
    final avenue = Path()
      ..moveTo(8, 69)
      ..lineTo(62, 93)
      ..lineTo(118, 76)
      ..lineTo(168, 83)
      ..moveTo(120, 40)
      ..lineTo(151, 114);
    canvas
      ..drawPath(
        avenue,
        paint
          ..strokeWidth = 4
          ..color = AppColors.lightSurface.withValues(alpha: .65),
      )
      ..restore();
    final fold = Path()
      ..addPolygon(const [
        Offset(58, 118),
        Offset(66, 43),
        Offset(108, 57),
        Offset(111, 134),
      ], true);
    canvas.drawPath(
      fold,
      Paint()
        ..shader = LinearGradient(
          colors: [
            AppColors.darkVoid.withValues(alpha: .23),
            AppColors.darkVoid.withValues(alpha: .04),
          ],
        ).createShader(const Rect.fromLTRB(60, 0, 110, 135)),
    );
    final trail = Path()
      ..moveTo(27, 93)
      ..lineTo(42, 88)
      ..lineTo(48, 71)
      ..lineTo(63, 66)
      ..lineTo(81, 72)
      ..lineTo(78, 88)
      ..lineTo(102, 95);
    canvas
      ..drawPath(
        trail,
        paint
          ..strokeWidth = 6
          ..strokeJoin = StrokeJoin.round
          ..color = paper,
      )
      ..drawPath(
        trail,
        paint
          ..strokeWidth = 3.5
          ..color = route,
      )
      ..drawCircle(
        const Offset(27, 93),
        5,
        paint..style = PaintingStyle.fill,
      )
      ..drawCircle(const Offset(27, 93), 2.5, paint..color = paper)
      ..restore()
      ..drawPath(
        edge,
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = ink.withValues(alpha: dark ? .45 : .2),
      )
      ..drawOval(
        const Rect.fromLTWH(89, 90, 26, 10),
        paint
          ..style = PaintingStyle.fill
          ..color = gold.withValues(alpha: .5),
      );
    final pin = Path()
      ..moveTo(102, 94)
      ..cubicTo(96, 87, 71, 56, 71, 34)
      ..cubicTo(71, -7, 133, -7, 133, 34)
      ..cubicTo(133, 56, 108, 87, 102, 94)
      ..close();
    canvas
      ..drawShadow(pin, AppColors.darkVoid.withValues(alpha: .6), 4, false)
      ..drawPath(
        pin,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.lightSurface,
              AppColors.premiumGoldDark,
              AppColors.premiumGoldLight,
            ],
            stops: [0, .36, 1],
          ).createShader(pin.getBounds()),
      )
      ..drawPath(
        pin,
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = AppColors.lightSurface.withValues(alpha: .75),
      );
  }

  @override
  bool shouldRepaint(_FoldedMap oldDelegate) =>
      oldDelegate.dark != dark || oldDelegate.gold != gold;
}
