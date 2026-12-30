import 'package:citymate/core/utils/device_preference.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// When the system requests higher contrast it always takes precedence.
enum ContrastMode { system, enhanced }

final contrastModeProvider = NotifierProvider<ContrastController, ContrastMode>(
  ContrastController.new,
);

class ContrastController extends DevicePreference<ContrastMode> {
  ContrastController()
    : super('contrast_mode', ContrastMode.values, ContrastMode.system);
}
