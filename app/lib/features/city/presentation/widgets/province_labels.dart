import 'dart:math' as math;

import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/city/domain/province.dart';
import 'package:flutter/material.dart';

/// A province's name, and the box on screen it has to fit inside.
@immutable
class LabelPlacement {
  const LabelPlacement({
    required this.province,
    required this.centre,
    required this.width,
    required this.height,
  });

  final Province province;

  /// Where the name is drawn, in screen points.
  final Offset centre;

  /// How wide and tall the province is on screen right now. A name is only
  /// drawn if it fits.
  final double width;
  final double height;
}

/// Province names, drawn in Flutter over the map.
///
/// **Not a MapLibre symbol layer, and that is the whole reason this file
/// exists.** MapLibre renders type from signed-distance-field glyphs it
/// fetches over HTTP from a font server. Using one would mean the names on
/// the city picker are the single part of that screen which needs a network
/// — on a map drawn entirely from a file in the bundle — and that they come
/// out in whatever face the server happens to serve rather than in the
/// app's own Manrope.
///
/// Drawing them here costs one batched projection each time the camera
/// stops. It buys the app's typography, its colours, correct behaviour in
/// aeroplane mode, and collision handling that can be reasoned about: a name
/// appears only when its province is genuinely big enough to hold it, so a
/// crowded corner stays quiet instead of turning into a pile of overlapping
/// words.
class ProvinceLabels extends StatelessWidget {
  const ProvinceLabels({required this.placements, super.key});

  final List<LabelPlacement> placements;

  @override
  Widget build(BuildContext context) {
    if (placements.isEmpty) return const SizedBox.shrink();
    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: _LabelPainter(
          placements: placements,
          textScaler: MediaQuery.textScalerOf(context),
        ),
      ),
    );
  }
}

class _LabelPainter extends CustomPainter {
  _LabelPainter({required this.placements, required this.textScaler});

  final List<LabelPlacement> placements;
  final TextScaler textScaler;

  /// Names are painted, not laid out as widgets. Eighty-one `Text`s inside a
  /// `Stack` would each carry an element, a render object and a layout pass
  /// on every camera move; a painter measures and draws them in one.
  static const double _fontSize = 11;

  /// A name has to sit inside its own province with room to spare, or it is
  /// not drawn. Without this the small ones — Yalova, Kilis, Osmaniye —
  /// spill their names across three neighbours.
  static const double _margin = 6;

  @override
  void paint(Canvas canvas, Size size) {
    // The open province is painted last so its name lands on top of any
    // neighbour's that got there first.
    final ordered = [...placements]
      ..sort((a, b) {
        if (a.province.isOpen == b.province.isOpen) return 0;
        return a.province.isOpen ? 1 : -1;
      });

    final drawn = <Rect>[];

    for (final placement in ordered) {
      final painter = TextPainter(
        text: TextSpan(
          text: placement.province.name,
          style: AppTextStyles.labelSmall
              .copyWith(
                fontSize: _fontSize,
                color: placement.province.isOpen
                    ? const Color(0xFFFFFFFF)
                    : const Color(0xFFD8DDE7),
                letterSpacing: 0.4,
                shadows: const [
                  Shadow(color: Color(0xCC0B0F17), blurRadius: 3),
                ],
              )
              .weighted(
                placement.province.isOpen ? FontWeight.w800 : FontWeight.w600,
              ),
        ),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
        maxLines: 1,
      )..layout();

      final box = Rect.fromCenter(
        center: placement.centre,
        width: painter.width,
        height: painter.height,
      );

      // Off screen, or the province is too small to hold its own name.
      if (!box.overlaps(Offset.zero & size)) continue;
      if (placement.width < painter.width + _margin * 2) continue;
      if (placement.height < painter.height + _margin) continue;

      // Somebody already has this space. Dropping the name is better than
      // stacking two on top of each other — an unreadable label is worse
      // than an absent one, and the list has every name in it regardless.
      final claim = box.inflate(2);
      if (drawn.any(claim.overlaps)) continue;
      drawn.add(claim);

      painter.paint(canvas, box.topLeft);
    }
  }

  @override
  bool shouldRepaint(_LabelPainter oldDelegate) =>
      oldDelegate.placements != placements ||
      oldDelegate.textScaler != textScaler;
}

/// Turns projected corners into placements.
///
/// Takes the flat list the map's batched projector returns — two points per
/// province, south-west then north-east — and pairs them back up. Kept out
/// of the widget so it can be tested without a map.
List<LabelPlacement> placementsFrom({
  required List<Province> provinces,
  required List<math.Point<num>> projected,
  required double devicePixelRatio,
}) {
  if (projected.length != provinces.length * 2) return const [];

  final placements = <LabelPlacement>[];
  for (var i = 0; i < provinces.length; i++) {
    // The platform returns physical pixels; Flutter paints in logical ones.
    final sw = projected[i * 2];
    final ne = projected[i * 2 + 1];
    final left = sw.x / devicePixelRatio;
    final right = ne.x / devicePixelRatio;
    final bottom = sw.y / devicePixelRatio;
    final top = ne.y / devicePixelRatio;

    placements.add(
      LabelPlacement(
        province: provinces[i],
        centre: Offset((left + right) / 2, (top + bottom) / 2),
        width: (right - left).abs(),
        height: (bottom - top).abs(),
      ),
    );
  }
  return placements;
}
