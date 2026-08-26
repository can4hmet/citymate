import 'dart:convert';

import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Builds the MapLibre style the map is drawn with, from three colours.
///
/// `assets/map/openfreemap_base.json` carries the *shape* of the map — which
/// layers exist, what they filter on, how wide a motorway is at zoom 14 —
/// and no colour at all. Every layer there names the role it should be
/// painted in (`metadata.citymate:roles`), and this file is the one place
/// those roles become colours. That split is what keeps CLAUDE.md §10's
/// promise that a map theme is three tokens: change [MapPalette.land] and
/// forty-one layers move together, because none of them has a colour of its
/// own to disagree with.
///
/// The derivation has one governing idea. **The road network is the lit part
/// of the city**: `mainRoad` is brighter than `land` in every theme, and
/// everything that is part of that network — side streets, rails, borders —
/// is a position on the one axis between the two.
///
/// Things that are *area* rather than line do not ride that axis, because it
/// is five times wider in a dark theme than in the light one and the same
/// fraction of it lands as a clear step in one and nothing in the other.
/// They take an absolute step away from the ground instead, in whichever
/// direction the ground has room to move. See [MapPalette._areaTint].
///
/// The one conditional is the road casing, and it is conditional because
/// cartography is. A casing is the darker line that draws a road's shape
/// when the road cannot draw its own. On a dark map it never can be needed:
/// a grey ribbon on near-black ground is already separated, and adding an
/// edge only muddies it. On a light map both the road and the ground are
/// near white, and without a line there is no road. So the gap between them
/// is measured, and the casing appears only when the gap is too small to do
/// the job by itself.
enum MapTheme {
  /// The default, light face. Chosen when the app is in its light theme —
  /// the map follows the app rather than asking the user to answer the same
  /// question twice (§10).
  defaultLight(
    label: 'Varsayılan',
    isPremium: false,
    land: AppColors.mapDefaultLightLand,
    water: AppColors.mapDefaultLightWater,
    mainRoad: AppColors.mapDefaultLightMainRoad,
  ),

  /// The default, dark face.
  defaultDark(
    label: 'Varsayılan',
    isPremium: false,
    land: AppColors.mapDefaultDarkLand,
    water: AppColors.mapDefaultDarkWater,
    mainRoad: AppColors.mapDefaultDarkMainRoad,
  ),

  /// The three below are identities rather than light/dark preferences, so
  /// they do not invert with the app's theme — someone who picked Neon Mor
  /// asked for neon purple, not for a purple that turns pale in daylight.
  inkBlue(
    label: 'Mürekkep Mavisi',
    isPremium: true,
    land: AppColors.mapInkBlueLand,
    water: AppColors.mapInkBlueWater,
    mainRoad: AppColors.mapInkBlueMainRoad,
  ),
  neonPurple(
    label: 'Neon Mor',
    isPremium: true,
    land: AppColors.mapNeonPurpleLand,
    water: AppColors.mapNeonPurpleWater,
    mainRoad: AppColors.mapNeonPurpleMainRoad,
  ),
  petrolGreen(
    label: 'Petrol Yeşili',
    isPremium: true,
    land: AppColors.mapPetrolGreenLand,
    water: AppColors.mapPetrolGreenWater,
    mainRoad: AppColors.mapPetrolGreenMainRoad,
  )
  ;

  const MapTheme({
    required this.label,
    required this.isPremium,
    required this.land,
    required this.water,
    required this.mainRoad,
  });

  /// What this theme is called in the app's own language.
  final String label;

  /// Whether choosing it requires a subscription (§8).
  final bool isPremium;

  final Color land;
  final Color water;
  final Color mainRoad;

  /// The free theme matching an app brightness. Only the default theme has
  /// two faces; the premium ones are returned as themselves by [palette].
  static MapTheme defaultFor(Brightness brightness) =>
      brightness == Brightness.dark ? defaultDark : defaultLight;

  MapPalette get palette =>
      MapPalette(land: land, water: water, mainRoad: mainRoad);
}

/// The three tokens of a map theme, and every colour derived from them.
@immutable
class MapPalette {
  const MapPalette({
    required this.land,
    required this.water,
    required this.mainRoad,
  });

  /// The ground the city sits on.
  final Color land;

  /// Sea, lakes and rivers.
  final Color water;

  /// The surface of a main road — the brightest thing on the ground.
  final Color mainRoad;

  /// How far apart ground and road are, as HSL lightness. This is the
  /// number the whole scheme is scaled against, and the one the casing
  /// decision is made on.
  double get _roadGap =>
      HSLColor.fromColor(mainRoad).lightness -
      HSLColor.fromColor(land).lightness;

  /// A position on the ground-to-road axis, for things that are part of the
  /// road network and therefore belong on it.
  Color _step(double t) => Color.lerp(land, mainRoad, t)!;

  /// A tint of the ground itself, for things that are *area* rather than
  /// line — a park, a wood, a block of housing.
  ///
  /// These cannot ride the ground-to-road axis. That axis is 0.24 wide in
  /// the dark themes and 0.05 in the light one, so the same fraction of it
  /// is a clear step in one and invisible in the other — measured on a
  /// device, which is where the light map turned out to be a wash of
  /// near-whites. An area tint is an absolute step instead, and it moves in
  /// whichever direction the ground has room to move: up from a near-black
  /// ground, down from a near-white one. Both give the same visible weight,
  /// and both match what maps of each polarity actually do — parks read
  /// lighter than a dark ground, built-up blocks read darker than a light
  /// one.
  Color _areaTint(double amount) {
    final ground = HSLColor.fromColor(land);
    final headroomUp = 1 - ground.lightness;
    final direction = headroomUp >= ground.lightness ? 1 : -1;
    return ground
        .withLightness((ground.lightness + direction * amount).clamp(0.0, 1.0))
        .toColor();
  }

  /// Woods, parks, residential blocks: the ground with something on it.
  Color get landRaised => _areaTint(0.035);

  /// Building footprints, and the hairline between two that touch.
  Color get building => _areaTint(0.022);
  Color get buildingOutline => _areaTint(0.055);

  /// Main roads and motorways.
  Color get roadBody => mainRoad;

  /// Side streets, service roads and footpaths — the same network, quieter.
  Color get roadMinor => _step(0.45);

  /// The line that draws a road's shape, needed only when the road cannot
  /// draw its own. See the class docs above for why this is a measurement
  /// and not a constant.
  ///
  /// Below the threshold, the road and the ground are close enough that
  /// without a line there is no road; the casing then goes *below* the
  /// ground rather than between the two, since there is nowhere else for it
  /// to go on a light map.
  Color get roadCasing {
    if (_roadGap.abs() >= _casingThreshold) return roadBody;
    final ground = HSLColor.fromColor(land);
    return ground
        .withLightness((ground.lightness - _casingDrop).clamp(0.0, 1.0))
        .toColor();
  }

  /// Rail and metro lines drawn by the basemap. Quieter than a road,
  /// because a rail line runs unbroken across the whole city.
  Color get rail => _step(0.32);

  /// The gap in a dashed rail line: the ground showing through.
  Color get railDash => land;

  /// Administrative borders from the basemap. Not the city boundary — that
  /// one is CityMate's own geometry and is drawn over the top.
  Color get boundary => _step(0.60);

  /// Street and place names. Type is not part of the ground-to-road ramp:
  /// on a light map both ends of that ramp are near white and any label
  /// derived from them would be unreadable. Labels take the app's own text
  /// colour for whichever side of the line this ground falls on, which also
  /// gives the premium dark themes correct type for free.
  Color get label => _groundIsDark
      ? AppColors.darkTextSecondary
      : AppColors.lightTextSecondary;

  /// The halo that keeps a label legible where it crosses a road: the
  /// ground itself, softened so it reads as a glow and not an outline.
  Color get labelHalo => land.withValues(alpha: 0.75);

  bool get _groundIsDark => land.computeLuminance() < 0.35;

  /// Below this much HSL lightness between ground and road, a road cannot
  /// separate itself and needs a drawn edge. Measured against the shipped
  /// themes: the default light map sits at 0.05, every dark one above 0.20.
  static const double _casingThreshold = 0.12;

  /// How far below the ground the casing sits when one is needed. Enough to
  /// read as a line at a phone's pixel density without turning a residential
  /// grid into a dark mesh.
  static const double _casingDrop = 0.09;

  Color? operator [](String role) => switch (role) {
    'land' => land,
    'landRaised' => landRaised,
    'water' => water,
    'building' => building,
    'buildingOutline' => buildingOutline,
    'roadBody' => roadBody,
    'roadMinor' => roadMinor,
    'roadCasing' => roadCasing,
    'rail' => rail,
    'railDash' => railDash,
    'boundary' => boundary,
    'label' => label,
    'labelHalo' => labelHalo,
    _ => null,
  };

  @override
  bool operator ==(Object other) =>
      other is MapPalette &&
      other.land == land &&
      other.water == water &&
      other.mainRoad == mainRoad;

  @override
  int get hashCode => Object.hash(land, water, mainRoad);
}

/// Thrown when the pinned basemap asks for a colour this file cannot name.
///
/// It means the two halves have drifted: someone re-pinned OpenFreeMap's
/// style and gave a layer a role that was never defined here. Failing is the
/// point — the alternative is a layer silently drawn in the wrong colour, or
/// not at all, on somebody's phone.
class UnknownMapRole implements Exception {
  const UnknownMapRole(this.role, this.layerId);

  final String role;
  final String layerId;

  @override
  String toString() =>
      'Layer "$layerId" asks for the colour role "$role", which map_style.dart '
      'does not define. Add it to MapPalette, or fix the role in '
      'tools/map/pin_basemap_style.py.';
}

/// Paints [baseStyle] — the pinned, colourless basemap — in [palette].
///
/// Returns a complete MapLibre style document as JSON, ready to hand to the
/// map. The input is left untouched, so the same base can be painted in
/// every theme without reloading it.
String buildMapStyle(String baseStyle, MapPalette palette) {
  final style = jsonDecode(baseStyle) as Map<String, dynamic>;
  final layers = (style['layers'] as List<dynamic>)
      .cast<Map<String, dynamic>>();

  for (final layer in layers) {
    final metadata = layer['metadata'] as Map<String, dynamic>?;
    final roles = metadata?['citymate:roles'] as Map<String, dynamic>?;
    if (roles == null || roles.isEmpty) continue;

    final paint =
        (layer['paint'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    for (final entry in roles.entries) {
      final colour = palette[entry.value as String];
      if (colour == null) {
        throw UnknownMapRole(entry.value as String, layer['id'] as String);
      }
      paint[entry.key] = mapCssColour(colour);
    }
    layer['paint'] = paint;
  }

  return jsonEncode(style);
}

/// A colour in the form the MapLibre style spec accepts.
///
/// Opaque colours are written as hex because it is shorter and reads in a
/// diff; anything carrying alpha has to go out as `rgba()`, since the spec's
/// hex form has no alpha channel.
///
/// Public because the city picker builds a style of its own from the same
/// palette (`features/city/data/province_canvas_palette.dart`), and two
/// spellings of the same colour is exactly the kind of drift this whole
/// file exists to prevent.
String mapCssColour(Color colour) {
  final r = (colour.r * 255).round();
  final g = (colour.g * 255).round();
  final b = (colour.b * 255).round();
  if (colour.a >= 1.0) {
    return '#'
        '${r.toRadixString(16).padLeft(2, '0')}'
        '${g.toRadixString(16).padLeft(2, '0')}'
        '${b.toRadixString(16).padLeft(2, '0')}';
  }
  final alpha = (colour.a * 1000).round() / 1000;
  return 'rgba($r,$g,$b,$alpha)';
}
