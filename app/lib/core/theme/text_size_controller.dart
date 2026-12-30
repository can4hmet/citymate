import 'package:citymate/core/utils/device_preference.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppTextSize {
  system(1),
  large(1.1),
  larger(1.2)
  ;

  const AppTextSize(this.factor);
  final double factor;

  TextScaler apply(TextScaler device) =>
      this == system ? device : _AppTextScaler(device, factor);
}

/// Keep the platform's curve: Android can enlarge body text and headings
/// by different amounts. Apply the extra size after scaling each font.
final class _AppTextScaler extends TextScaler {
  const _AppTextScaler(this.device, this.factor);

  final TextScaler device;
  final double factor;

  @override
  double scale(double fontSize) => device.scale(fontSize) * factor;

  // Estimate for old widgets. Layout uses scale() with the actual font size.
  @override
  double get textScaleFactor => scale(14) / 14;

  @override
  bool operator ==(Object other) =>
      other is _AppTextScaler &&
      device == other.device &&
      factor == other.factor;

  @override
  int get hashCode => Object.hash(device, factor);
}

final textSizeProvider = NotifierProvider<TextSizeController, AppTextSize>(
  TextSizeController.new,
);

class TextSizeController extends DevicePreference<AppTextSize> {
  TextSizeController()
    : super('text_size', AppTextSize.values, AppTextSize.system);
}
