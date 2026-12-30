import 'dart:async';
import 'dart:math';

import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/motion/ambient_motion.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/features/map/data/map_style.dart';
import 'package:citymate/features/map/data/satellite.dart';
import 'package:citymate/features/settings/application/location_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

/// Everything the map needs to be drawn, with no mention of how.
///
/// This exists so the map can be replaced in tests. `MapLibreMap` is a
/// platform view: in a widget test it occupies space and renders nothing,
/// and any test that wanted to check a screen's layout, its dark theme or
/// its Turkish text at 1.3x would be checking it around a hole. Screens
/// depend on [mapSurfaceBuilderProvider] instead, and a test overrides it
/// with something measurable — the same seam `FakeAuthRepository` gives the
/// auth screens.
@immutable
class MapSurfaceSpec {
  const MapSurfaceSpec({
    required this.styleJson,
    required this.initialCamera,
    required this.onReady,
    this.cameraBounds,
    this.onCameraMove,
    this.minZoom,
    this.maxZoom,
    this.loadColour,
    this.onFeatureTap,
    this.tappableLayers = const <String>[],
    this.layerFilters = const <String, List<dynamic>>{},
    this.zoomEnabled = true,
    this.showLocation = false,
    this.images = const <String, Uint8List>{},
    this.satellite,
    this.onSatelliteError,
    this.showAttribution = true,
  });

  /// Display the on-device position without following or moving the camera.
  final bool showLocation;
  final SatelliteImage? satellite;
  final VoidCallback? onSatelliteError;

  /// A complete MapLibre style document, already painted in the theme's
  /// colours by [buildMapStyle].
  final String styleJson;

  /// Where the camera starts.
  final CameraPosition initialCamera;

  /// Opt in to native camera updates only on maps that show a scale.
  final ValueChanged<CameraPosition>? onCameraMove;

  /// The box the camera may not leave. Null leaves it free; §2's promise
  /// that a chosen city cannot be panned out of is enforced by passing the
  /// province's own bounds here.
  final LatLngBounds? cameraBounds;

  /// How far the camera may pull back, in map zoom levels. Null leaves that
  /// edge open — [MinMaxZoomPreference.unbounded]'s lower bound.
  ///
  /// The city screen passes the arrival zoom itself, minus a small
  /// tolerance, so pinching out can shrink the province a little but never
  /// past the frame it opened in — §2's "whole boundary on screen" is a
  /// floor here, not just a starting position. Null everywhere else.
  final double? minZoom;

  /// How far the camera may push in, in map zoom levels. Null leaves that
  /// edge open.
  ///
  /// The vector tiles this app draws stop carrying new detail past roughly
  /// z14 — past that MapLibre only rescales geometry it already has. A
  /// ceiling here (the city screen uses 18) stops "zoom" from turning into
  /// pure magnification of nothing.
  final double? maxZoom;

  /// What to paint underneath while the first tiles are on their way. The
  /// theme's ground, so the map arrives as itself rather than as a white
  /// flash (§1.9).
  final Color? loadColour;

  /// Called once the style has loaded and the map is showing something.
  final VoidCallback onReady;

  /// Called with the tapped feature's `properties`, when a tap lands on
  /// one of [tappableLayers].
  ///
  /// The screen asks "which shape was that", not "hand me the controller".
  /// Keeping the seam at this height is what lets a test drive a tap
  /// without a platform view: hit-testing a rendered polygon is the map's
  /// job and there is nothing to gain from re-proving it in Dart, but
  /// *what the screen does about it* is worth every test it gets.
  final void Function(Map<String, dynamic> properties)? onFeatureTap;

  /// Which layers a tap is allowed to hit. Empty means taps are ignored.
  final List<String> tappableLayers;

  /// Whether the map's own attribution button is shown.
  ///
  /// On by default and it stays on wherever OpenStreetMap data is drawn:
  /// ODbL requires the credit and §12 lists it among the notices this
  /// product owes. The city picker is the one screen that draws none — its
  /// shapes are the HDX boundary file out of the app's own bundle, credited
  /// in docs/veri-kaynaklari.md and in the legal section, with no tile,
  /// glyph or sprite from anyone. A button crediting a source that is not
  /// on screen is not an attribution, it is a smudge in the corner.
  ///
  /// The plugin has no flag for this, so it is done by pushing the button
  /// off the edge — the only lever it exposes.
  final bool showAttribution;

  /// Filter expressions to push onto layers that already exist in the
  /// style, by layer id.
  ///
  /// Whether the scale may be changed at all.
  ///
  /// Off for the country picker. That map has one job — point at the
  /// province you are in — and a scale it can answer it at; letting it be
  /// pinched only produces two ways to get lost, a country too small to
  /// hit and a coastline too large to place. It is dragged, not zoomed,
  /// the way an atlas page is.
  final bool zoomEnabled;

  /// This is how a selection is drawn. Putting the selected slug into the
  /// style document instead would mean re-encoding it on every tap, and
  /// that document carries 310 KB of province geometry — a parse and an
  /// encode in the frame where someone has just touched the screen, for a
  /// change of one string. A filter is pushed to the layer in place.
  final Map<String, List<dynamic>> layerFilters;

  /// Pictures the style refers to by name, handed to the map once its style
  /// has loaded.
  ///
  /// This is how the picker gets province names *into* the map without a
  /// glyph server: each name is rendered by Flutter into a small PNG and
  /// registered here, and a symbol layer draws it (see
  /// pictures drawn at run time and registered by name. Unused by the city
  /// the ground is filled with.
  final Map<String, Uint8List> images;
}

/// The zoom range [_MapLibreSurface] hands the map.
///
/// Worked out as its own function, not inline in `build()`, so a test can
/// check it directly: `MapLibreMap` is a platform view, and this project
/// already keeps those out of widget tests rather than pumping one and
/// measuring around the hole it leaves (see `FakeMapSurface` in
/// city_map_view_test.dart).
///
/// [MapSurfaceSpec.zoomEnabled] being off wins outright over
/// [MapSurfaceSpec.minZoom]/[MapSurfaceSpec.maxZoom]: that is the country
/// picker's own lock to a single scale (see the field's doc comment), a
/// different reason from this one, and the two are never set together.
@visibleForTesting
MinMaxZoomPreference zoomPreferenceFor(MapSurfaceSpec spec) {
  if (!spec.zoomEnabled) {
    return MinMaxZoomPreference(
      spec.initialCamera.zoom,
      spec.initialCamera.zoom,
    );
  }
  if (spec.minZoom == null && spec.maxZoom == null) {
    return MinMaxZoomPreference.unbounded;
  }
  return MinMaxZoomPreference(spec.minZoom, spec.maxZoom);
}

/// Check what the native renderer actually drew, not just whether the
/// TileJSON endpoint was up. A whole province should include place names.
/// At street scale an empty viewport (forest, open water) is valid.
@visibleForTesting
Future<bool> satelliteLabelsMissing(
  MapLibreMapController controller,
  LatLngBounds province,
  Size size,
) async {
  bool coversCity(LatLngBounds view) =>
      view.contains(province.southwest) && view.contains(province.northeast);
  if (size.isEmpty || !coversCity(await controller.getVisibleRegion())) {
    return false;
  }
  final labels = await controller.queryRenderedFeaturesInRect(
    Offset.zero & size,
    const [
      'place_city_large',
      'place_city',
      'place_town',
      'place_village',
      'place_suburb',
      'place_other',
    ],
    null,
  );
  // A gesture can move the camera while the native query is in flight.
  return labels.isEmpty && coversCity(await controller.getVisibleRegion());
}

/// Builds the actual map surface. Overridden in tests.
typedef MapSurfaceBuilder =
    Widget Function(BuildContext context, MapSurfaceSpec spec);

/// The real map. Overridden in tests with a fake that draws a measurable box.
final mapSurfaceBuilderProvider = Provider<MapSurfaceBuilder>(
  (ref) => _buildMapLibreSurface,
);

Widget _buildMapLibreSurface(BuildContext context, MapSurfaceSpec spec) =>
    _MapLibreSurface(spec: spec);

/// Holds the controller, which is the only way to ask the map what is under
/// a tap. Stateful for that reason alone.
class _MapLibreSurface extends StatefulWidget {
  const _MapLibreSurface({required this.spec});

  final MapSurfaceSpec spec;

  @override
  State<_MapLibreSurface> createState() => _MapLibreSurfaceState();
}

class _MapLibreSurfaceState extends State<_MapLibreSurface> {
  MapLibreMapController? _controller;
  bool _styleLoaded = false;
  int _generation = 0;
  Timer? _watchdog;
  Completer<void>? _firstIdle;

  @override
  void initState() {
    super.initState();
    _beginStyle();
  }

  void _beginStyle() {
    _releaseIdleWait();
    _styleLoaded = false;
    _watchdog?.cancel();
    _generation++;
    if (widget.spec.satellite != null) {
      _watchdog = Timer(const Duration(seconds: 12), _fallback);
    }
  }

  void _fallback() {
    if (!mounted) return;
    _releaseIdleWait();
    _watchdog?.cancel();
    _generation++;
    widget.spec.onSatelliteError?.call();
  }

  @override
  void dispose() {
    _releaseIdleWait();
    _watchdog?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(_MapLibreSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The plugin applies the new style to the same native map. Its camera,
    // location layer and gestures stay with it, custom sources do not.
    if (oldWidget.spec.styleJson != widget.spec.styleJson) {
      _beginStyle();
      return;
    }
    if (!mapEquals(oldWidget.spec.layerFilters, widget.spec.layerFilters)) {
      _applyFilters();
    }
    if (!mapEquals(oldWidget.spec.images, widget.spec.images)) {
      unawaited(_registerImages());
    }
  }

  /// Pushes the current filters at the map.
  ///
  /// Called on every change *and* once the style has loaded, because a
  /// filter set before the layer exists is dropped on the floor — and the
  /// first selection can easily arrive before the style is up on a cold
  /// start.
  void _applyFilters() {
    final controller = _controller;
    if (controller == null || !_styleLoaded) return;
    for (final entry in widget.spec.layerFilters.entries) {
      // Fire and forget: a filter that fails to apply is a highlight that
      // does not appear, never a broken screen, and there is nothing
      // useful to do about it here.
      unawaited(controller.setFilter(entry.key, entry.value));
    }
  }

  Future<void> _handleStyleLoaded() async {
    if (!mounted || _styleLoaded) return;
    _styleLoaded = true;
    final generation = _generation;
    bool current() => mounted && generation == _generation;
    final image = widget.spec.satellite;
    if (image != null) {
      try {
        final controller = _controller!;
        const id = 'citymate-satellite';
        await controller.addImageSource(id, image.bytes, image.corners);
        if (!current()) return;
        // Arm before insertion so the first idle event cannot slip
        // between the native render and the getLayerIds reply.
        final idle = Completer<void>();
        _firstIdle = idle;
        await controller.addRasterLayer(
          id,
          id,
          const RasterLayerProperties(rasterFadeDuration: 0),
          belowLayerId: satelliteAnchor,
        );
        if (!current()) return;
        // Style loaded alone doesn't tell us whether the native raster
        // was inserted, or whether it could cover labels or the mask.
        final layers = await controller.getLayerIds();
        if (!current()) return;
        if (!layers.contains(id) ||
            layers.indexOf(id) >= layers.indexOf(satelliteAnchor)) {
          throw StateError('Satellite overlay unavailable');
        }
        // Keep the same timeout for the entire operation, including
        // an idle notification or label query that never completes.
        await idle.future;
        if (!mounted || generation != _generation) return;
        final size = context.size;
        if (size == null ||
            await satelliteLabelsMissing(
              controller,
              image.province.bounds,
              size,
            )) {
          throw StateError('Satellite labels unavailable');
        }
        if (!current()) return;
        _watchdog?.cancel();
      } on Object {
        if (current()) _fallback();
        return;
      }
    }
    await _registerImages();
    if (!current()) return;
    _applyFilters();
    widget.spec.onReady();
  }

  // The final position can arrive with the idle event alone.
  void _cameraIdle() {
    final position = _controller?.cameraPosition;
    if (mounted && position != null) widget.spec.onCameraMove?.call(position);
  }

  void _releaseIdleWait() {
    final idle = _firstIdle;
    _firstIdle = null;
    idle?.complete();
  }

  Future<void> _registerImages() async {
    final controller = _controller;
    if (controller == null || !_styleLoaded) return;
    for (final entry in widget.spec.images.entries) {
      await controller.addImage(entry.key, entry.value);
    }
  }

  Future<void> _handleTap(Point<double> point, LatLng position) async {
    final spec = widget.spec;
    final controller = _controller;
    if (controller == null ||
        spec.onFeatureTap == null ||
        spec.tappableLayers.isEmpty) {
      return;
    }

    // A finger is wider than a pixel, and a province edge is one. Querying
    // a small box around the tap rather than the point itself is the
    // difference between "tapped Mersin" and "tapped nothing" for anyone
    // aiming at a narrow shape — Yalova and Kilis are a few millimetres
    // across at this zoom.
    const slop = 12.0;
    final box = Rect.fromCenter(
      center: Offset(point.x, point.y),
      width: slop * 2,
      height: slop * 2,
    );
    final features = await controller.queryRenderedFeaturesInRect(
      box,
      spec.tappableLayers,
      null,
    );
    if (!mounted || features.isEmpty) return;

    final properties = (features.first as Map<String, dynamic>)['properties'];
    if (properties is Map<String, dynamic>) {
      spec.onFeatureTap!(properties);
    }
  }

  @override
  Widget build(BuildContext context) {
    final spec = widget.spec;
    return MapLibreMap(
      styleString: spec.styleJson,
      myLocationEnabled: spec.showLocation,
      initialCameraPosition: spec.initialCamera,
      cameraTargetBounds: spec.cameraBounds == null
          ? CameraTargetBounds.unbounded
          : CameraTargetBounds(spec.cameraBounds),
      onMapCreated: (controller) => _controller = controller,
      trackCameraPosition: spec.onCameraMove != null,
      onCameraMove: spec.onCameraMove,
      onCameraIdle: spec.onCameraMove == null ? null : _cameraIdle,
      onMapClick: _handleTap,
      onStyleLoadedCallback: _handleStyleLoaded,
      onMapIdle: _releaseIdleWait,
      // The plugin's logo stays off by default and the brand on screen is
      // CityMate's. The attribution button stays on, deliberately:
      // OpenStreetMap's licence requires the credit and §12 lists it among
      // the notices this product owes, and it carries that without taking a
      // corner of the map permanently.
      compassEnabled: false,
      // Left at the plugin's own default corner (bottomRight) rather than
      // pinned to topLeft, which used to sit directly under the rail's
      // glass pill — attribution and a control overlapping in the one
      // corner neither should share (§12 wants the credit legible, not
      // fighting a control for space). Margins still need setting: the
      // default sits flush against the edge, under the home indicator.
      attributionButtonMargins: !spec.showAttribution
          ? const Point<num>(-4000, -4000)
          : Point<num>(
              AppSpacing.space1,
              MediaQuery.paddingOf(context).bottom + AppSpacing.space1,
            ),
      foregroundLoadColor: spec.loadColour ?? Colors.transparent,
      // The map is not a compass and not a flight simulator. Rotation and
      // tilt make a city harder to read and give a user two more ways to get
      // lost in a screen whose whole promise is that they cannot (§2).
      rotateGesturesEnabled: false,
      tiltGesturesEnabled: false,
      // Both the gesture and the scale itself, because turning the gesture
      // off alone still leaves a double tap and any programmatic move able
      // to change it.
      zoomGesturesEnabled: spec.zoomEnabled,
      doubleClickZoomEnabled: spec.zoomEnabled,
      minMaxZoomPreference: zoomPreferenceFor(spec),
    );
  }
}

/// The map, in the app's current theme.
///
/// Fades in once the style has loaded rather than snapping from the load
/// colour to a finished map — the difference between a screen that arrives
/// and one that blinks. Held still by the system's reduce-motion setting and
/// by [AmbientMotion.debugStill] (§1.5).
class CityMapView extends ConsumerStatefulWidget {
  const CityMapView({
    required this.initialCamera,
    this.cameraBounds,
    this.onReady,
    super.key,
  });

  /// Where the camera starts.
  final CameraPosition initialCamera;

  /// The box the camera may not leave.
  final LatLngBounds? cameraBounds;

  /// Called once the map is showing something.
  final VoidCallback? onReady;

  @override
  ConsumerState<CityMapView> createState() => _CityMapViewState();
}

class _CityMapViewState extends ConsumerState<CityMapView> {
  bool _ready = false;

  void _handleReady() {
    if (!mounted || _ready) return;
    setState(() => _ready = true);
    widget.onReady?.call();
  }

  @override
  Widget build(BuildContext context) {
    final palette = MapTheme.defaultFor(Theme.of(context).brightness).palette;
    final baseStyle = ref.watch(basemapSkeletonProvider);
    final showLocation =
        (ModalRoute.isCurrentOf(context) ?? true) &&
        ref.watch(mapLocationVisibleProvider);
    final still = context.reducedMotion || AmbientMotion.debugStill;

    return ColoredBox(
      color: palette.land,
      child: baseStyle.when(
        // No spinner: the ground is already the right colour, and a ring
        // turning over a map that is about to appear says less than the map
        // arriving does (§1.5).
        loading: () => const SizedBox.expand(),
        error: (error, stack) => const SizedBox.expand(),
        data: (base) {
          final surface = ref.watch(mapSurfaceBuilderProvider)(
            context,
            MapSurfaceSpec(
              styleJson: buildMapStyle(
                base,
                palette,
                textScaler: MediaQuery.textScalerOf(context),
              ),
              showLocation: showLocation,
              initialCamera: widget.initialCamera,
              cameraBounds: widget.cameraBounds,
              loadColour: palette.land,
              onReady: _handleReady,
            ),
          );
          return AnimatedOpacity(
            opacity: _ready ? 1 : 0,
            duration: still ? Duration.zero : const Duration(milliseconds: 420),
            curve: Curves.easeOut,
            child: surface,
          );
        },
      ),
    );
  }
}

/// The pinned, colourless basemap, read from the bundle once per run.
///
/// Kept in a provider rather than a `FutureBuilder` per map so that opening
/// a second map — or repainting this one in another theme — does not read
/// 18 KB off disk again.
final basemapSkeletonProvider = FutureProvider<String>((ref) async {
  return rootBundle.loadString('assets/map/openfreemap_base.json');
});
