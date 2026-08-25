import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/motion/ambient_motion.dart';
import 'package:citymate/features/city/data/province_canvas_style.dart';
import 'package:citymate/features/city/data/province_repository.dart';
import 'package:citymate/features/city/domain/map_fit.dart';
import 'package:citymate/features/city/domain/province.dart';
import 'package:citymate/features/city/presentation/widgets/province_labels.dart';
import 'package:citymate/features/map/presentation/widgets/city_map_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

/// Turkey, drawn as 81 shapes on the app's own ground.
///
/// The country's extent is measured from the provinces rather than typed in,
/// and the opening zoom is worked out for the actual screen before the first
/// frame — see [zoomToFit] for why fitting afterwards would be visible.
///
/// The camera is caged to the country. Panning off to the Atlantic on a
/// screen whose entire content is Turkey is not freedom, it is a way to end
/// up looking at nothing with no way back.
class ProvinceCanvas extends ConsumerStatefulWidget {
  const ProvinceCanvas({
    required this.atlas,
    required this.onProvinceTapped,
    this.selected,
    this.onReady,
    this.obscured = EdgeInsets.zero,
    this.onSelectionMoved,
    super.key,
  });

  final ProvinceAtlas atlas;

  /// Called when a tap lands on a province — open or closed. A closed one
  /// still answers; §1.6 leaves no room for a shape that swallows a tap.
  final void Function(Province province) onProvinceTapped;

  /// The province drawn with a highlight, if any.
  final Province? selected;

  /// Called once the shapes are on screen.
  final VoidCallback? onReady;

  /// Where the selected province currently sits on screen, or null when
  /// nothing is selected or it has scrolled away.
  ///
  /// The screen uses it to decide which end to put the card at. The map
  /// cannot move out from under a card — it is locked to one parallel — so
  /// the card moves instead.
  final void Function(Offset? centre)? onSelectionMoved;

  /// How much of the canvas is covered by things floating over it — the
  /// search panel above, the card below.
  ///
  /// The country is framed inside what is left, not inside the whole
  /// screen. Fitting to the full height put İstanbul and the Black Sea
  /// coast behind the search panel, where they could be neither seen nor
  /// tapped: the shapes were drawn, the panel was simply on top of them.
  final EdgeInsets obscured;

  @override
  ConsumerState<ProvinceCanvas> createState() => _ProvinceCanvasState();
}

class _ProvinceCanvasState extends ConsumerState<ProvinceCanvas> {
  late final LatLngBounds _country = unionOf(
    widget.atlas.provinces.map((province) => province.bounds),
  );

  bool _ready = false;
  List<LabelPlacement> _labels = const [];

  /// Recomputed whenever the camera stops. The corners go out in one batch
  /// and come back in the same order, which is why the projector takes a
  /// list rather than being called per province.
  Future<void> _placeLabels(MapProjector project) async {
    final provinces = widget.atlas.provinces;
    final corners = <LatLng>[
      for (final province in provinces) ...[
        province.bounds.southwest,
        province.bounds.northeast,
      ],
    ];

    final projected = await project(corners);
    if (!mounted) return;
    final placements = placementsFrom(
      provinces: provinces,
      projected: projected,
      devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
    );
    setState(() => _labels = placements);
    _reportSelection(placements);
  }

  /// Tells the screen where the selection is, after the current frame.
  ///
  /// After, not during: this is called from `didUpdateWidget`, which runs
  /// inside the build phase, and the listener's `setState` would be a
  /// setState-during-build. That failure is silent enough to cost an hour —
  /// the card simply never moved.
  void _reportSelection(List<LabelPlacement> placements) {
    final report = widget.onSelectionMoved;
    if (report == null) return;
    final selected = widget.selected;

    Offset? centre;
    if (selected != null) {
      for (final placement in placements) {
        if (placement.province == selected) {
          centre = placement.centre;
          break;
        }
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) report(centre);
    });
  }

  @override
  void didUpdateWidget(ProvinceCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) _reportSelection(_labels);
  }

  /// Rebuilt only when the colours change, never when the selection does.
  String? _style;
  ProvinceCanvasColours? _styleColours;

  String _styleFor(ProvinceCanvasColours colours) {
    if (_style != null && _styleColours == colours) return _style!;
    _styleColours = colours;
    return _style = buildProvinceCanvasStyle(
      colours: colours,
      provincesGeoJson: widget.atlas.geoJson,
    );
  }

  void _handleReady() {
    if (!mounted || _ready) return;
    setState(() => _ready = true);
    widget.onReady?.call();
  }

  void _handleFeature(Map<String, dynamic> properties) {
    final slug = properties['slug'];
    if (slug is! String) return;
    final province = widget.atlas.bySlug(slug);
    if (province != null) widget.onProvinceTapped(province);
  }

  @override
  Widget build(BuildContext context) {
    final colours = ProvinceCanvasColours(brand: context.colors.brand);
    const voidColour = ProvinceCanvasColours.ground;
    final still = context.reducedMotion || AmbientMotion.debugStill;

    return ColoredBox(
      color: voidColour,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final screen = constraints.biggest;
          // Scale and axis-lock are two separate problems, and trying to
          // solve both with one number is what produced three wrong maps.
          //
          // The scale is chosen here: the country is drawn to fill this
          // fraction of the screen's height. Filling it entirely puts
          // Turkey four and a half screens wide, because the country is
          // short and wide and a phone is neither — at that scale the
          // picker opens on Yozgat. Filling the width instead leaves the
          // provinces a 20 pt band, too small to carry their own names.
          // Six tenths is where a province is big enough to be labelled and
          // the country is under three screens across.
          const heightFraction = 0.6;
          final zoom = zoomToFit(
            _country,
            Size(screen.width, screen.height * heightFraction),
            axis: FitAxis.height,
            padding: 0,
          );

          final surface = ref.watch(mapSurfaceBuilderProvider)(
            context,
            MapSurfaceSpec(
              styleJson: _styleFor(colours),
              initialCamera: CameraPosition(
                // Dead centre. There is nowhere else it could be: the
                // country is exactly one screen tall.
                target: centreOf(_country),
                zoom: zoom,
              ),
              // Dragged, not pinched. See MapSurfaceSpec.zoomEnabled.
              zoomEnabled: false,
              // Nothing on this screen comes from OpenStreetMap.
              showAttribution: false,
              // The axis lock: a cage with no height at all, so the camera
              // runs along one parallel and cannot leave it. See
              // [lockedToParallel].
              cameraBounds: lockedToParallel(_country),
              loadColour: voidColour,
              onReady: _handleReady,
              onCameraSettled: _placeLabels,
              tappableLayers: const <String>[provinceFillLayerId],
              onFeatureTap: _handleFeature,
              layerFilters: {
                for (final layer in const [
                  provinceSelectedFillLayerId,
                  provinceSelectedLayerId,
                ])
                  layer: selectionFilter(widget.selected?.slug),
              },
            ),
          );

          return AnimatedOpacity(
            opacity: _ready ? 1 : 0,
            duration: still ? Duration.zero : const Duration(milliseconds: 360),
            curve: Curves.easeOut,
            child: Stack(
              fit: StackFit.expand,
              children: [
                surface,
                // Names go over the map rather than into it. See
                // ProvinceLabels for why a symbol layer was the wrong tool.
                ProvinceLabels(placements: _labels),
              ],
            ),
          );
        },
      ),
    );
  }
}
