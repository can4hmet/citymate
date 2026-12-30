/// The camera arithmetic for putting a bounding box on a screen.
///
/// MapLibre can fit bounds itself, but only *after* the map exists and only
/// as an animation — `initialCameraPosition` takes a target and a zoom, so
/// something has to work out the zoom before the first frame. Doing it here
/// rather than fitting on the ready callback is the difference between a
/// country that is already on screen and one that visibly jumps into place
/// a beat after the screen opens.
///
/// Everything below is Web Mercator, which is the projection the map draws
/// in: longitude is linear, latitude is not.
library;

import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

/// Tile size the zoom scale is defined against. MapLibre's vector tiles are
/// 512 px, not the 256 of the older raster convention — get this wrong and
/// every fit is out by exactly one zoom level.
const double _tileSize = 512;

/// Latitude beyond which Mercator runs away to infinity. Nothing in Turkey
/// comes near it; the clamp is here so a bad bounds cannot produce a NaN
/// zoom and a black screen.
const double _mercatorLimit = 85.05112878;

/// Ground resolution at the camera centre, per logical pixel. Web Mercator
/// uses the WGS84 equatorial radius and scales by latitude.
double metresPerPixel(CameraPosition camera) {
  const circumference = 2 * math.pi * 6378137;
  final latitude = camera.target.latitude.clamp(
    -_mercatorLimit,
    _mercatorLimit,
  );
  final worldPixels = _tileSize * math.pow(2, camera.zoom);
  return circumference * math.cos(latitude * math.pi / 180) / worldPixels;
}

/// Where [latitude] falls on the projected world, as 0 (north) to 1 (south).
double _mercatorY(double latitude) {
  final clamped = latitude.clamp(-_mercatorLimit, _mercatorLimit);
  final radians = clamped * math.pi / 180;
  return 0.5 - math.log(math.tan(math.pi / 4 + radians / 2)) / (2 * math.pi);
}

/// Which axis a fit has to satisfy.
enum FitAxis {
  /// Both, so the whole box is on screen. What a city map wants.
  both,

  /// Height only, letting the box run off the sides. What the country
  /// picker wants: Turkey is three times wider than it is tall, and fitting
  /// its width leaves provinces too small to name or to hit. Fitting its
  /// height instead gives shapes worth looking at and a map that is dragged
  /// sideways — which is how an atlas has always worked.
  height,

  /// Width only.
  width,
}

/// The zoom at which [bounds] just fits inside [size].
///
/// [padding] is the fraction of the screen left as breathing room on each
/// axis — 0.08 keeps a province's edge off the glass, which matters here
/// because the edge *is* the subject.
///
/// [overscan] draws the box larger than the fit, in multiples: 1.3 means the
/// box ends up 1.3 screens across and has to be dragged to be seen whole.
/// The country picker needs it, because a country is not a phone. Turkey is
/// three times wider than it is tall and a phone is twice as tall as it is
/// wide, so no single scale both fills the screen and shows the whole thing:
/// fitting the width leaves a thin band adrift in empty space, fitting the
/// height leaves three screens of dragging before you find Edirne. A small
/// overscan on the width is the middle — the country is most of what you
/// see, and there is a little left over on each side to pull into view.
///
/// Returns the smaller of the two axes' zooms, so the box fits in both
/// directions rather than one of them overflowing.
double zoomToFit(
  LatLngBounds bounds,
  Size size, {
  double padding = 0.08,
  FitAxis axis = FitAxis.both,
  double overscan = 1,
}) {
  if (size.width <= 0 || size.height <= 0) return 0;

  final usable = 1 - padding * 2;
  final longitudeSpan =
      (bounds.northeast.longitude - bounds.southwest.longitude).abs();
  final latitudeSpan =
      (_mercatorY(bounds.southwest.latitude) -
              _mercatorY(bounds.northeast.latitude))
          .abs();

  final zooms = <double>[
    if (longitudeSpan > 0 && axis != FitAxis.height)
      _log2(size.width * usable / (_tileSize * longitudeSpan / 360)),
    if (latitudeSpan > 0 && axis != FitAxis.width)
      _log2(size.height * usable / (_tileSize * latitudeSpan)),
  ];
  if (zooms.isEmpty) return 0;
  return zooms.reduce(math.min) + _log2(overscan);
}

double _log2(double value) => math.log(value) / math.ln2;

/// The middle of [bounds], in the projection rather than in raw degrees.
///
/// Averaging the two latitudes would put the centre south of where it
/// looks: Mercator stretches the north, so the visual middle of a tall box
/// is not the arithmetic middle of its edges. Turkey is 6° tall and the
/// error is small, but it is free to be right.
LatLng centreOf(LatLngBounds bounds) {
  final middleY =
      (_mercatorY(bounds.southwest.latitude) +
          _mercatorY(bounds.northeast.latitude)) /
      2;
  final radians =
      2 * math.atan(math.exp((0.5 - middleY) * 2 * math.pi)) - math.pi / 2;
  return LatLng(
    radians * 180 / math.pi,
    (bounds.southwest.longitude + bounds.northeast.longitude) / 2,
  );
}

/// Moves a camera target by a number of screen pixels, at a given zoom.
///
/// The map centres itself on its target, but a screen is not all visible:
/// this one has a search panel floating over the top of it and a card over
/// the bottom. Fitting a country to the full height puts its northern edge
/// behind the panel, where it can be neither seen nor tapped — which is
/// exactly what happened to İstanbul and the whole Black Sea coast.
///
/// MapLibre's `CameraPosition` has no padding, so the correction is made
/// here: work out how far the visible rectangle's centre sits from the
/// screen's, and move the target the other way by that much.
///
/// Positive [dy] moves the target *north*, which pushes what it was looking
/// at further down the screen.
LatLng shiftTarget(LatLng target, double zoom, {double dy = 0, double dx = 0}) {
  if (dy == 0 && dx == 0) return target;
  final worldPixels = _tileSize * math.pow(2, zoom);

  final y = _mercatorY(target.latitude) - dy / worldPixels;
  final latitude =
      (2 * math.atan(math.exp((0.5 - y) * 2 * math.pi)) - math.pi / 2) *
      180 /
      math.pi;

  return LatLng(
    latitude.clamp(-_mercatorLimit, _mercatorLimit),
    target.longitude + dx / worldPixels * 360,
  );
}

/// A cage with no height: the camera may travel east and west along one
/// parallel and nowhere else.
///
/// MapLibre's `cameraTargetBounds` constrains the camera *target*, so a box
/// with a single latitude pins the target to that latitude while leaving its
/// longitude free. That is the whole vertical lock, and it has to be done
/// this way: the map is a platform view, its pan gestures never reach
/// Flutter, and there is no gesture to intercept.
///
/// Two earlier attempts failed for the same reason — they left the box some
/// height, on the theory that the cage held the viewport rather than the
/// target, and any height at all is room for the country to slide up into
/// empty sea.
LatLngBounds lockedToParallel(LatLngBounds bounds) {
  final latitude = centreOf(bounds).latitude;
  return LatLngBounds(
    southwest: LatLng(latitude, bounds.southwest.longitude),
    northeast: LatLng(latitude, bounds.northeast.longitude),
  );
}

/// Grows [bounds] by the size of the viewport at [zoom] in [size].
///
/// A camera cage and a fit will fight each other unless this is done.
/// MapLibre's `cameraTargetBounds` keeps the *viewport* inside the box, not
/// the target, so a box smaller than what the screen shows forces the map to
/// zoom in until it fits — which is how a picker asked to open at zoom 4.04
/// opened at 5.6 instead, on the Mediterranean coast, with no country in
/// sight. The cage still stops a drift to the Atlantic; it just no longer
/// has an opinion about the scale.
LatLngBounds roomToPan(LatLngBounds bounds, Size size, double zoom) {
  final worldPixels = _tileSize * math.pow(2, zoom);
  final halfLon = size.width / worldPixels * 360 / 2;

  final halfY = size.height / worldPixels / 2;
  double latAt(double y) =>
      (2 * math.atan(math.exp((0.5 - y) * 2 * math.pi)) - math.pi / 2) *
      180 /
      math.pi;

  return LatLngBounds(
    southwest: LatLng(
      latAt(_mercatorY(bounds.southwest.latitude) + halfY),
      bounds.southwest.longitude - halfLon,
    ),
    northeast: LatLng(
      latAt(_mercatorY(bounds.northeast.latitude) - halfY),
      bounds.northeast.longitude + halfLon,
    ),
  );
}

/// The smallest box containing all of [boxes].
///
/// Used to find the country's own extent from the provinces themselves,
/// rather than from four numbers typed into this file that would be wrong
/// the moment the boundary source is refreshed.
LatLngBounds unionOf(Iterable<LatLngBounds> boxes) {
  final list = boxes.toList(growable: false);
  if (list.isEmpty) {
    throw ArgumentError('cannot take the union of no boxes');
  }
  var south = list.first.southwest.latitude;
  var west = list.first.southwest.longitude;
  var north = list.first.northeast.latitude;
  var east = list.first.northeast.longitude;
  for (final box in list.skip(1)) {
    south = math.min(south, box.southwest.latitude);
    west = math.min(west, box.southwest.longitude);
    north = math.max(north, box.northeast.latitude);
    east = math.max(east, box.northeast.longitude);
  }
  return LatLngBounds(
    southwest: LatLng(south, west),
    northeast: LatLng(north, east),
  );
}

/// Pulls a camera cage in by half the viewport, so the *content* stops at
/// the edge of the screen rather than the camera target doing so.
///
/// MapLibre's `cameraTargetBounds` constrains where the camera may look, not
/// what the screen may show. A cage set to the country's own extent
/// therefore lets the target travel all the way to the last meridian of
/// Turkey — at which point half the screen is beyond the country and the
/// map has been dragged into a field of nothing. Pulling the cage in by half
/// a screen puts the country's edge on the screen's edge instead, which is
/// where a dragged atlas page stops.
///
/// [margin] is the sliver of sheet deliberately left showing past the coast,
/// so the country never looks cropped by the bezel.
///
/// If the country is narrower than the viewport there is nothing to pan and
/// the cage collapses to its own centre.
LatLngBounds tightenToViewport(
  LatLngBounds cage,
  Size viewport,
  double zoom, {
  double margin = 12,
}) {
  final worldPixels = _tileSize * math.pow(2, zoom);
  final inset = (viewport.width / 2 - margin) / worldPixels * 360;

  final west = cage.southwest.longitude + inset;
  final east = cage.northeast.longitude - inset;
  if (west >= east) {
    final middle = (cage.southwest.longitude + cage.northeast.longitude) / 2;
    return LatLngBounds(
      southwest: LatLng(cage.southwest.latitude, middle),
      northeast: LatLng(cage.northeast.latitude, middle),
    );
  }

  return LatLngBounds(
    southwest: LatLng(cage.southwest.latitude, west),
    northeast: LatLng(cage.northeast.latitude, east),
  );
}
