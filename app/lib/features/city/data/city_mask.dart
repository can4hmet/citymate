import 'dart:convert';

import 'package:citymate/features/discovery/data/discovery_repository.dart'
    show PublishedPlace;
import 'package:citymate/features/map/data/map_style.dart';
import 'package:flutter/painting.dart';

/// Source and layer ids for the city cut-out.
const String cityPlacesSourceId = 'city-hospitals';
const String cityPlacesLayerId = 'city-hospital-points';
const String cityMaskSourceId = 'city-mask';
const String cityMaskLayerId = 'city-mask-fill';
const String cityEdgeSourceId = 'city-edge';
const String cityEdgeLayerId = 'city-edge-line';

/// The whole world, as a ring. Wound counter-clockwise, which is what the
/// GeoJSON spec asks of an exterior ring and what keeps renderers from
/// disagreeing about which side of it is inside.
///
/// 85.05° rather than 90°: Web Mercator does not reach the poles, and a
/// ring that claims to is a ring with an undefined edge.
const List<List<double>> _worldRing = [
  [-180, -85.05112878],
  [180, -85.05112878],
  [180, 85.05112878],
  [-180, 85.05112878],
  [-180, -85.05112878],
];

/// Turns a province's geometry into the shape of everything that is *not*
/// that province.
///
/// This is CLAUDE.md §2's signature sentence made literal: the area outside
/// the chosen city is not dimmed, it is gone. A dimming overlay would leave
/// the neighbours legible under a wash, and the promise is that there is no
/// map out there at all — so the app paints its own ground over the world
/// and cuts one province-shaped hole in it.
///
/// A polygon with holes is exactly that shape: the world as the outer ring,
/// every part of the province as an inner ring. Islands come along for free,
/// which matters for a province with 260 km of coastline.
///
/// The province's *own* holes — a lake, an enclave — are deliberately not
/// carried through. Punching them back into the mask would re-cover a lake
/// inside Mersin with void, which is not what anyone means by "outside the
/// city".
Map<String, dynamic> worldWithout(Map<String, dynamic> geometry) {
  final rings = <List<dynamic>>[List<dynamic>.from(_worldRing)];

  switch (geometry['type']) {
    case 'Polygon':
      final polygon = geometry['coordinates'] as List<dynamic>;
      if (polygon.isNotEmpty) rings.add(polygon.first as List<dynamic>);
    case 'MultiPolygon':
      for (final polygon in geometry['coordinates'] as List<dynamic>) {
        final parts = polygon as List<dynamic>;
        if (parts.isNotEmpty) rings.add(parts.first as List<dynamic>);
      }
    default:
      throw FormatException('cannot mask a ${geometry['type']}');
  }

  if (rings.length == 1) {
    throw const FormatException('the city has no outline to cut out');
  }

  return {'type': 'Polygon', 'coordinates': rings};
}

/// Pulls one province's feature out of the provinces document.
///
/// Returns null when there is no such province, which is the deep-link case
/// — `/sehir/atlantis` has to land on the picker rather than throw.
Map<String, dynamic>? featureForSlug(String provincesGeoJson, String slug) {
  final decoded = jsonDecode(provincesGeoJson) as Map<String, dynamic>;
  for (final feature in decoded['features'] as List<dynamic>) {
    final typed = feature as Map<String, dynamic>;
    final properties = typed['properties'] as Map<String, dynamic>;
    if (properties['slug'] == slug) return typed;
  }
  return null;
}

/// The city's map: the basemap, with everything outside the city removed.
///
/// Takes a base style already painted by `buildMapStyle` and adds two layers
/// on top of it — the mask, and the city's own edge. Both go last, so no
/// street, label or coastline can draw over the boundary that defines the
/// screen.
String buildCityMapStyle({
  required String paintedBaseStyle,
  required MapPalette palette,
  required Map<String, dynamic> cityGeometry,
  required Color voidColour,
  List<PublishedPlace> hospitals = const [],
  Color? hospitalColor,
}) {
  final style = jsonDecode(paintedBaseStyle) as Map<String, dynamic>;
  final sources = style['sources'] as Map<String, dynamic>;
  var layers = (style['layers'] as List<dynamic>).cast<Map<String, dynamic>>();

  // boundary_state (OSM's admin_level-4 line, drawn everywhere with no zoom
  // limit) survives the mask exactly where the mask's hole is — which, once
  // a city is open, is only along that province's own edge. That is the
  // same line cityEdgeLayerId is about to draw from CityMate's own
  // geometry, so leaving both in is two independent sources for one
  // boundary: the same "a fraction of a pixel apart reads as a glow nobody
  // asked for" risk the mask layer's own fill-antialias:false comment
  // below names, here doubling an edge instead of a fill. The picker
  // screen still shares this same painted style for its neighbouring
  // provinces' borders, so the drop happens here — on the city path only —
  // rather than in the generator or in [buildMapStyle].
  layers = layers.where((layer) => layer['id'] != 'boundary_state').toList();
  style['layers'] = layers;

  sources[cityMaskSourceId] = {
    'type': 'geojson',
    'data': {
      'type': 'Feature',
      'properties': <String, dynamic>{},
      'geometry': worldWithout(cityGeometry),
    },
  };
  sources[cityEdgeSourceId] = {
    'type': 'geojson',
    'data': {
      'type': 'Feature',
      'properties': <String, dynamic>{},
      'geometry': cityGeometry,
    },
  };

  // Keep features under the city mask. Carry only the public lookup key,
  // never an account, address or review, into the native map.
  if (hospitals.isNotEmpty && hospitalColor != null) {
    sources[cityPlacesSourceId] = {
      'type': 'geojson',
      'data': {
        'type': 'FeatureCollection',
        'features': [
          for (final place in hospitals)
            {
              'type': 'Feature',
              'properties': {'place_id': place.id},
              'geometry': {
                'type': 'Point',
                'coordinates': [place.longitude, place.latitude],
              },
            },
        ],
      },
    };
    layers.add({
      'id': cityPlacesLayerId,
      'type': 'circle',
      'source': cityPlacesSourceId,
      'paint': {
        'circle-radius': 9,
        'circle-color': mapCssColour(hospitalColor),
        'circle-stroke-width': 2,
        'circle-stroke-color': mapCssColour(voidColour),
      },
    });
  }

  layers
    ..add({
      'id': cityMaskLayerId,
      'type': 'fill',
      'source': cityMaskSourceId,
      'paint': {
        'fill-color': mapCssColour(voidColour),
        // Antialiasing off: the mask meets the city along a boundary that
        // the edge layer draws immediately afterwards, and two antialiased
        // edges a fraction of a pixel apart produce a seam of half-lit
        // pixels that reads as a glow nobody asked for.
        'fill-antialias': false,
      },
    })
    ..add({
      'id': cityEdgeLayerId,
      'type': 'line',
      'source': cityEdgeSourceId,
      'layout': {'line-join': 'round', 'line-cap': 'round'},
      'paint': {
        'line-color': mapCssColour(palette.roadMinor),
        // Thin, and §10 says so: the boundary is the subject of the screen
        // but it is not a border on a poster. It grows a little with zoom
        // so it stays a line rather than becoming a hair.
        'line-width': [
          'interpolate',
          ['linear'],
          ['zoom'],
          6,
          1.0,
          12,
          2.0,
        ],
      },
    });

  return jsonEncode(style);
}
