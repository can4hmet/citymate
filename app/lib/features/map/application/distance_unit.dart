import 'package:citymate/core/utils/device_preference.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum DistanceUnit { km, mi }

final distanceUnitProvider =
    NotifierProvider<DistanceUnitPreference, DistanceUnit>(
      DistanceUnitPreference.new,
    );

class DistanceUnitPreference extends DevicePreference<DistanceUnit> {
  DistanceUnitPreference()
    : super('distance_unit', DistanceUnit.values, DistanceUnit.km);
}
