import 'package:citymate/features/map/presentation/widgets/city_map_view.dart';
import 'package:flutter/material.dart';

/// Stands in for the real MapLibre surface in widget tests.
///
/// `MapLibreMap` is a platform view. Under `flutter test` it takes up space
/// and draws nothing, so a screen built around it can only be checked around
/// a hole — which is no way to verify the things §1.6 actually asks about a
/// screen: that it survives 320 px, 1.3x text, a long Turkish name and both
/// themes.
///
/// This draws a plain box of the same colour instead, and keeps every spec
/// it was handed so a test can assert what the map was *asked* for: which
/// style, which camera, which bounds. Whether MapLibre then honours that is
/// MapLibre's business, checked on a device.
class FakeMapSurface {
  final List<MapSurfaceSpec> specs = [];

  /// The last spec the map was built with.
  MapSurfaceSpec get last => specs.last;

  /// Whether the map has been asked for at all.
  bool get wasBuilt => specs.isNotEmpty;

  /// Tells the widget the style has loaded, the way MapLibre would.
  void finishLoading() {
    for (final spec in specs) {
      spec.onReady();
    }
  }

  Widget build(BuildContext context, MapSurfaceSpec spec) {
    specs.add(spec);
    return ColoredBox(
      key: const Key('fake-map-surface'),
      color: spec.loadColour ?? const Color(0x00000000),
      child: const SizedBox.expand(),
    );
  }
}
