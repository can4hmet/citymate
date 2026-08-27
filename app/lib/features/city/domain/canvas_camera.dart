/// The arithmetic behind the city picker's own canvas.
///
/// The picker no longer runs a map engine. It draws eighty-one polygons on a
/// surface the app paints itself, which means the projection, the scale and
/// the cage are all ours — and all plain numbers, testable without a
/// platform view, a style document or a frame.
///
/// Everything is Web Mercator, the same projection the city map uses, so a
/// shape drawn here and the same shape drawn on the real map are the same
/// shape. Longitude is linear; latitude is not.
library;

import 'dart:math' as math;

import 'dart:ui' show lerpDouble;

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// The side of the projected world, in the units paths are built in.
///
/// Any constant would do — it cancels out of every ratio below. 1024 keeps a
/// province's coordinates in the tens, which is small enough that a `Path`
/// built from them has no precision trouble and large enough that
/// `Path.contains` is not deciding a hit on the fourth decimal place.
const double kWorldSize = 1024;

/// Latitude beyond which Mercator runs to infinity.
const double _mercatorLimit = 85.05112878;

/// Longitude to world x.
double worldX(double longitude) => (longitude + 180) / 360 * kWorldSize;

/// Latitude to world y. North is small, because screens count down.
double worldY(double latitude) {
  final clamped = latitude.clamp(-_mercatorLimit, _mercatorLimit);
  final radians = clamped * math.pi / 180;
  final y = 0.5 - math.log(math.tan(math.pi / 4 + radians / 2)) / (2 * math.pi);
  return y * kWorldSize;
}

/// World x back to longitude.
double longitudeAt(double x) => x / kWorldSize * 360 - 180;

/// World y back to latitude.
double latitudeAt(double y) {
  final normalised = y / kWorldSize;
  return (2 * math.atan(math.exp((0.5 - normalised) * 2 * math.pi)) -
          math.pi / 2) *
      180 /
      math.pi;
}

/// Projects a `Offset(longitude, latitude)` pair into world space.
Offset projectDegrees(Offset degrees) =>
    Offset(worldX(degrees.dx), worldY(degrees.dy));

/// Where the camera is looking, and how close.
///
/// [focus] is the point on the screen the camera's [centre] lands on. It is
/// not the middle of the screen: the picker floats a rail over the top of
/// the canvas and a dock over the foot, and a country centred on the glass
/// is a country with its northern coast behind a search field. See
/// [CanvasFraming.focus].
@immutable
class CanvasCamera {
  const CanvasCamera({
    required this.centre,
    required this.scale,
    required this.focus,
  });

  /// The world point under [focus].
  final Offset centre;

  /// Screen pixels per world unit.
  final double scale;

  /// Where on the screen [centre] is drawn.
  final Offset focus;

  Offset toScreen(Offset world) => (world - centre) * scale + focus;

  Offset toWorld(Offset screen) => (screen - focus) / scale + centre;

  /// The world rectangle currently on screen, for culling.
  Rect visibleWorld(Size viewport) => Rect.fromPoints(
    toWorld(Offset.zero),
    toWorld(Offset(viewport.width, viewport.height)),
  );

  CanvasCamera copyWith({Offset? centre, double? scale, Offset? focus}) =>
      CanvasCamera(
        centre: centre ?? this.centre,
        scale: scale ?? this.scale,
        focus: focus ?? this.focus,
      );

  @override
  bool operator ==(Object other) =>
      other is CanvasCamera &&
      other.centre == centre &&
      other.scale == scale &&
      other.focus == focus;

  @override
  int get hashCode => Object.hash(centre, scale, focus);
}

/// How the country is framed inside a screen that is partly covered.
///
/// Two scales come out of this, and they are the whole opening sequence:
/// [openingScale] shows the country entire, [restingScale] is the one it
/// settles at. Nothing else about the picker's camera is a decision.
@immutable
class CanvasFraming {
  const CanvasFraming({
    required this.viewport,
    required this.obscured,
    required this.country,
  });

  /// The whole canvas.
  final Size viewport;

  /// What floats over it: the rail above, the dock below.
  final EdgeInsets obscured;

  /// The country's extent, in world units.
  final Rect country;

  /// The part of the canvas nothing is floating over.
  Rect get visible => Rect.fromLTRB(
    obscured.left,
    obscured.top,
    math.max(obscured.left + 1, viewport.width - obscured.right),
    math.max(obscured.top + 1, viewport.height - obscured.bottom),
  );

  /// Where the camera's centre lands. The middle of what can be seen.
  Offset get focus => visible.center;

  /// The scale the picker opens at: the whole country inside the visible
  /// rectangle, with a margin, so the first thing anyone sees is the shape
  /// of the country rather than a piece of it.
  ///
  /// [margin] is the fraction of the visible rectangle left as air.
  double openingScale({double margin = 0.14}) {
    if (country.width <= 0 || country.height <= 0) return 1;
    final usable = 1 - margin * 2;
    return math.min(
      visible.width * usable / country.width,
      visible.height * usable / country.height,
    );
  }

  /// The scale the picker rests at.
  ///
  /// The country is drawn to fill [heightFraction] of the visible height and
  /// is then wider than the screen — which is the point. Turkey is two and a
  /// third times wider than it is tall and a phone is the other way round;
  /// fitting the width leaves provinces a thin band, too small to name or to
  /// hit. Fitting a fraction of the height gives shapes worth touching and a
  /// map that is dragged sideways, the way an atlas page is.
  double restingScale({double heightFraction = 0.78}) {
    if (country.height <= 0) return 1;
    return visible.height * heightFraction / country.height;
  }

  /// The camera at rest, dead centre.
  CanvasCamera camera(double scale) =>
      CanvasCamera(centre: country.center, scale: scale, focus: focus);

  /// Keeps the country from being dragged off the screen.
  ///
  /// The camera runs along one parallel — there is nothing to see north or
  /// south of a country that already fits the height — and stops when the
  /// country's edge reaches the screen's edge, less [bleed] pixels of sheet
  /// deliberately left showing so the coast never looks cropped by the
  /// bezel.
  ///
  /// **The margin is wide enough for a name to stand in.** Edirne and
  /// Şırnak are too small to be labelled inside, so their names are set out
  /// over the sheet beside them (see `placeLabels`) — and with twenty
  /// pixels of slack the westernmost of those was permanently half off the
  /// glass, unreachable because the camera would not travel that far.
  ///
  /// If the country is narrower than the screen there is nothing to pan and
  /// the centre is pinned.
  Offset clamp(Offset centre, double scale, {double bleed = 64}) {
    final halfWidth = (visible.width / 2 - bleed) / scale;
    final west = country.left + halfWidth;
    final east = country.right - halfWidth;
    final x = west >= east ? country.center.dx : centre.dx.clamp(west, east);
    return Offset(x, country.center.dy);
  }

  @override
  bool operator ==(Object other) =>
      other is CanvasFraming &&
      other.viewport == viewport &&
      other.obscured == obscured &&
      other.country == country;

  @override
  int get hashCode => Object.hash(viewport, obscured, country);
}

/// The opening descent: what the picker does between being opened and being
/// usable.
///
/// **A screen that opens on a piece of a map has told you nothing.** The
/// picker rests at a scale where Turkey is two and a half screens wide,
/// which is right for choosing a province and wrong for arriving: the first
/// thing on screen would be central Anatolia, with no way to know that the
/// country continues past both edges. So it opens on the whole country,
/// small, as its own silhouette — §4's "Türkiye'nin kendi sınırları" and
/// nothing else — and then descends to the working scale while the internal
/// borders and the names ink themselves in.
///
/// Held here rather than in the widget because it is arithmetic, and
/// arithmetic in a `State` can only be checked by driving frames at it.
abstract final class CanvasDescent {
  const CanvasDescent._();

  /// How long the whole thing takes.
  static const Duration duration = Duration(milliseconds: 1500);

  /// Held still for the first tenth, so the country is read as a whole
  /// before it starts to grow.
  static const Curve _zoom = Interval(0.10, 1, curve: Curves.easeInOutCubic);

  /// The internal borders arrive while the country is still growing: they
  /// belong to it, and a province is worth outlining as soon as it is big
  /// enough to aim at.
  static const Curve _borders = Interval(0.34, 0.82, curve: Curves.easeOut);

  /// The names arrive last, and deliberately later than the borders. They
  /// are placed for the resting scale (see `placeLabels`), so any earlier
  /// and they would arrive sitting on top of each other.
  static const Curve _names = Interval(0.58, 1, curve: Curves.easeOut);

  /// The scale at [t], between the opening frame and the resting one.
  static double scaleAt(CanvasFraming framing, double t) => lerpDouble(
    framing.openingScale(),
    framing.restingScale(),
    _zoom.transform(t),
  )!;

  /// How far in the internal borders are at [t]. Zero is the opening frame,
  /// where the country is one silhouette.
  static double bordersAt(double t) => _borders.transform(t);

  /// How far in the names are at [t].
  static double namesAt(double t) => _names.transform(t);
}

/// How the country answers a finger.
///
/// **The map moves further than the hand, and keeps going after it.** A
/// one-to-one drag is correct for a document you are reading and wrong for
/// a country you are travelling across: Turkey is two and a half screens
/// wide at the resting scale, so an honest 1:1 means three full swipes to
/// get from Edirne to Van, and each of them stops dead the instant the
/// finger lifts. What that reads as is a heavy sheet being shoved. What it
/// should read as is a carriage on a rail — it takes the push, it overruns
/// a little, and it coasts.
///
/// Both numbers here are that one idea. Neither is Flutter's default,
/// deliberately: a scrollable list wants 1:1 and a short glide because you
/// are aiming at rows, and nobody is aiming at anything on this map.
abstract final class CanvasDrag {
  const CanvasDrag._();

  /// How far the country travels for a given finger movement.
  ///
  /// A quarter more than the hand. Enough to feel light under the finger,
  /// not so much that the country outruns it and the map feels slippery —
  /// past about 1.4 the shape you were aiming at is gone before you stop.
  static const double gain = 1.25;

  /// The friction the glide decays against.
  ///
  /// Flutter's scroll physics uses 0.135. This is looser, so a throw
  /// carries about half again as far: the distance a friction simulation
  /// travels is its velocity over the natural log of this, and going from
  /// 0.135 to 0.28 changes that divisor from 2.0 to 1.27.
  static const double friction = 0.28;

  /// Below this, in screen pixels a second, the glide has stopped.
  ///
  /// A friction simulation is only *done* at a velocity of 1e-4, which from
  /// a real throw is several seconds of ticking after the country has
  /// visibly come to rest — several seconds of frames nobody asked for
  /// (§1.9).
  static const double stillness = 1.5;

  /// The world distance a finger movement of [delta] screen pixels moves
  /// the camera at [scale].
  static double pan(double delta, double scale) => delta * gain / scale;

  /// The world velocity a throw of [pixelsPerSecond] starts the glide at.
  static double throwAt(double pixelsPerSecond, double scale) =>
      pixelsPerSecond * gain / scale;
}
