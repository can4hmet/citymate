import 'package:citymate/features/map/presentation/widgets/city_map_view.dart';
import 'package:flutter/material.dart';

/// A map that draws a box and reports itself ready on the first frame.
///
/// `MapLibreMap` is a platform view: in a widget test it takes up space and
/// renders nothing, its ready callback never fires, and anything faded in
/// behind that callback stays invisible forever. Any test that wanted to
/// check a screen's layout, its dark theme, or its Turkish text at 1.3x
/// would be measuring around a hole that never fills.
///
/// This is the seam `mapSurfaceBuilderProvider` exists for — the same one
/// `FakeAuthRepository` gives the auth screens. It exposes the spec it was
/// handed so a test can assert on the camera, the cage and the filters, and
/// it can be told to deliver a feature tap without a rendered polygon to
/// aim at.
class FakeMapSurface extends StatefulWidget {
  const FakeMapSurface({required this.spec, super.key});

  final MapSurfaceSpec spec;

  /// The spec handed to the most recently built fake.
  ///
  /// Reset it in `setUp`; reading a value left behind by the previous test
  /// is the one way this can lie.
  static MapSurfaceSpec? lastSpec;

  /// Drives a tap on a feature, as if someone had hit that shape.
  static void tapFeature(Map<String, dynamic> properties) =>
      lastSpec?.onFeatureTap?.call(properties);

  @override
  State<FakeMapSurface> createState() => _FakeMapSurfaceState();
}

class _FakeMapSurfaceState extends State<FakeMapSurface> {
  @override
  void initState() {
    super.initState();
    FakeMapSurface.lastSpec = widget.spec;
    // After the frame, so a setState in the callback does not land during
    // build. The real map's callback is asynchronous for the same reason.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.spec.onReady();
    });
  }

  @override
  void didUpdateWidget(FakeMapSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    FakeMapSurface.lastSpec = widget.spec;
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: widget.spec.loadColour ?? const Color(0x00000000),
    child: const SizedBox.expand(),
  );
}

/// Drop this into a `ProviderScope` to keep the real map out of a test.
// Type left to inference: Riverpod has renamed the override type across
// major versions, and naming it here would pin this file to one of them
// for no benefit.
// Riverpod has renamed the override type across major versions, and naming
// it here would pin this file to one of them for no benefit.
// ignore: specify_nonobvious_property_types
final fakeMapSurface = mapSurfaceBuilderProvider.overrideWithValue(
  (context, spec) => FakeMapSurface(spec: spec),
);
