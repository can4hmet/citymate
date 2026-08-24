import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/motion/ambient_motion.dart';
import 'package:citymate/features/city/data/province_canvas_style.dart';
import 'package:citymate/features/city/data/province_repository.dart';
import 'package:citymate/features/city/domain/map_fit.dart';
import 'package:citymate/features/city/domain/province.dart';
import 'package:citymate/features/map/data/map_style.dart';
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

  @override
  ConsumerState<ProvinceCanvas> createState() => _ProvinceCanvasState();
}

class _ProvinceCanvasState extends ConsumerState<ProvinceCanvas> {
  late final LatLngBounds _country = unionOf(
    widget.atlas.provinces.map((province) => province.bounds),
  );

  bool _ready = false;

  /// Rebuilt only when the palette changes, never when the selection does.
  String? _style;
  MapPalette? _stylePalette;
  Color? _styleVoid;

  String _styleFor(MapPalette palette, Color voidColour) {
    if (_style != null && _stylePalette == palette && _styleVoid == voidColour) {
      return _style!;
    }
    _stylePalette = palette;
    _styleVoid = voidColour;
    return _style = buildProvinceCanvasStyle(
      palette: palette,
      provincesGeoJson: widget.atlas.geoJson,
      voidColour: voidColour,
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
    final theme = Theme.of(context);
    final palette = MapTheme.defaultFor(theme.brightness).palette;
    // The same token the rest of the app paints its ground with. §2's
    // "outside the city there is no map" is only true if the nothing on
    // this screen is the app's own nothing, not a colour that resembles it.
    final voidColour = context.colors.voidColor;
    final still = context.reducedMotion || AmbientMotion.debugStill;

    return ColoredBox(
      color: voidColour,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final surface = ref.watch(mapSurfaceBuilderProvider)(
            context,
            MapSurfaceSpec(
              styleJson: _styleFor(palette, voidColour),
              initialCamera: CameraPosition(
                target: centreOf(_country),
                zoom: zoomToFit(_country, constraints.biggest),
              ),
              cameraBounds: _country,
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
