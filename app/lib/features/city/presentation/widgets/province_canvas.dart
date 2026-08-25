import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/motion/ambient_motion.dart';
import 'package:citymate/features/city/data/province_canvas_style.dart';
import 'package:citymate/features/city/data/province_repository.dart';
import 'package:citymate/features/city/domain/map_fit.dart';
import 'package:citymate/features/city/domain/province.dart';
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
    final appColours = context.colors;
    // The same token the rest of the app paints its ground with. §2's
    // "outside the city there is no map" is only true if the nothing on
    // this screen is the app's own nothing, not a colour that resembles it.
    final voidColour = appColours.voidColor;
    final colours = ProvinceCanvasColours(
      ground: voidColour,
      ink: appColours.textPrimary,
      brand: appColours.brand,
    );
    final still = context.reducedMotion || AmbientMotion.debugStill;

    return ColoredBox(
      color: voidColour,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final screen = constraints.biggest;
          final visible = Size(
            screen.width - widget.obscured.horizontal,
            screen.height - widget.obscured.vertical,
          );
          // Width, drawn a third larger than it fits. Fitting the height
          // instead was tried on a device and was much worse: Turkey came
          // out three screens wide and the picker opened on the
          // Mediterranean coast with no country in sight. See [zoomToFit]'s
          // overscan for why neither axis works on its own.
          final zoom = zoomToFit(
            _country,
            visible,
            axis: FitAxis.width,
            overscan: 1.3,
          );

          final surface = ref.watch(mapSurfaceBuilderProvider)(
            context,
            MapSurfaceSpec(
              styleJson: _styleFor(colours),
              initialCamera: CameraPosition(
                target: shiftTarget(
                  centreOf(_country),
                  zoom,
                  // The visible rectangle's centre is this far below the
                  // screen's; the target moves the other way so the country
                  // lands in the middle of what can actually be seen.
                  dy: (widget.obscured.top - widget.obscured.bottom) / 2,
                ),
                zoom: zoom,
              ),
              // Dragged, not pinched. See MapSurfaceSpec.zoomEnabled.
              zoomEnabled: false,
              // Grown by a viewport, so the cage limits where the country
              // can be dragged to and has no say in how close it is drawn.
              cameraBounds: roomToPan(_country, screen, zoom),
              loadColour: voidColour,
              onReady: _handleReady,
              tappableLayers: const <String>[provinceFillLayerId],
              onFeatureTap: _handleFeature,
              layerFilters: {
                provinceSelectedLayerId: selectionFilter(widget.selected?.slug),
              },
            ),
          );

          return AnimatedOpacity(
            opacity: _ready ? 1 : 0,
            duration: still ? Duration.zero : const Duration(milliseconds: 360),
            curve: Curves.easeOut,
            child: surface,
          );
        },
      ),
    );
  }
}
