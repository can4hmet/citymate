import 'dart:math' as math;

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/city/domain/map_fit.dart';
import 'package:citymate/features/map/application/distance_unit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

class MapScaleBar extends ConsumerWidget {
  const MapScaleBar({required this.camera, super.key});

  final CameraPosition camera;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unit = ref.watch(distanceUnitProvider);
    final resolution = metresPerPixel(camera);
    final colors = context.colors;
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          const inset = AppSpacing.space1;
          final width = math.min(96, constraints.maxWidth - 2 * inset);
          final metres = width * resolution;
          final (factor, symbol, spoken) = switch (unit) {
            DistanceUnit.km when metres >= 1000 => (1000.0, 'km', 'kilometre'),
            DistanceUnit.km => (1.0, 'm', 'metre'),
            DistanceUnit.mi when metres >= 1609.344 => (1609.344, 'mi', 'mil'),
            DistanceUnit.mi => (0.3048, 'ft', 'fit'),
          };
          if (!metres.isFinite || metres < factor) {
            return const SizedBox.shrink();
          }
          final distance = _roundDown(metres / factor);
          final tick = BorderSide(color: colors.accent, width: 2);
          return Semantics(
            label: 'Harita ölçeği, $distance $spoken',
            excludeSemantics: true,
            container: true,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: inset,
                vertical: AppSpacing.half,
              ),
              decoration: BoxDecoration(
                color: colors.surface.withValues(alpha: .95),
                borderRadius: BorderRadius.circular(AppRadii.small),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$distance $symbol',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.label.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  Container(
                    key: const Key('map-scale-line'),
                    width: distance * factor / resolution,
                    height: 6,
                    decoration: BoxDecoration(
                      border: Border(
                        left: tick,
                        right: tick,
                        bottom: BorderSide(color: colors.textPrimary, width: 2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Largest whole 1, 2 or 5 × a power of ten that fits the available width.
  static int _roundDown(double limit) {
    var step = 1.0;
    while (step * 10 <= limit) {
      step *= 10;
    }
    if (step * 5 <= limit) return (step * 5).toInt();
    if (step * 2 <= limit) return (step * 2).toInt();
    return step.toInt();
  }
}
