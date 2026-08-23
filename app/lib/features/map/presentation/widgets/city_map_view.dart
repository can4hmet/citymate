import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/motion/ambient_motion.dart';
import 'package:citymate/features/map/data/map_style.dart';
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
    this.loadColour,
  });

  /// A complete MapLibre style document, already painted in the theme's
  /// colours by [buildMapStyle].
  final String styleJson;

  /// Where the camera starts.
  final CameraPosition initialCamera;

  /// The box the camera may not leave. Null leaves it free; §2's promise
  /// that a chosen city cannot be panned out of is enforced by passing the
  /// province's own bounds here.
  final LatLngBounds? cameraBounds;

  /// What to paint underneath while the first tiles are on their way. The
  /// theme's ground, so the map arrives as itself rather than as a white
  /// flash (§1.9).
  final Color? loadColour;

  /// Called once the style has loaded and the map is showing something.
  final VoidCallback onReady;
}

/// Builds the actual map surface. Overridden in tests.
typedef MapSurfaceBuilder =
    Widget Function(BuildContext context, MapSurfaceSpec spec);

/// The real map. Overridden in tests with a fake that draws a measurable box.
final mapSurfaceBuilderProvider = Provider<MapSurfaceBuilder>(
  (ref) => _buildMapLibreSurface,
);

Widget _buildMapLibreSurface(BuildContext context, MapSurfaceSpec spec) {
  return MapLibreMap(
    styleString: spec.styleJson,
    initialCameraPosition: spec.initialCamera,
    cameraTargetBounds: spec.cameraBounds == null
        ? CameraTargetBounds.unbounded
        : CameraTargetBounds(spec.cameraBounds),
    onStyleLoadedCallback: spec.onReady,
    // The plugin's logo stays off by default and the brand on screen is
    // CityMate's. The attribution button stays on, deliberately:
    // OpenStreetMap's licence requires the credit and §12 lists it among
    // the notices this product owes, and it carries that without taking a
    // corner of the map permanently.
    compassEnabled: false,
    foregroundLoadColor: spec.loadColour ?? Colors.transparent,
    // The map is not a compass and not a flight simulator. Rotation and
    // tilt make a city harder to read and give a user two more ways to get
    // lost in a screen whose whole promise is that they cannot (§2).
    rotateGesturesEnabled: false,
    tiltGesturesEnabled: false,
  );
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
    this.theme,
    this.cameraBounds,
    this.onReady,
    super.key,
  });

  /// Where the camera starts.
  final CameraPosition initialCamera;

  /// Which map theme to paint. Defaults to the free theme matching the app's
  /// brightness, which is what makes a dark app open a dark map (§10).
  final MapTheme? theme;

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
    final theme =
        widget.theme ?? MapTheme.defaultFor(Theme.of(context).brightness);
    final palette = theme.palette;
    final baseStyle = ref.watch(basemapSkeletonProvider);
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
              styleJson: buildMapStyle(base, palette),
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
