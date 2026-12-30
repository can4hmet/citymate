import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A suggestion only. Travelling never silently changes the account's schedule.
/// Offsets and abbreviations cannot describe daylight-saving transitions.
final FutureProvider<String?> deviceTimeZoneProvider =
    FutureProvider.autoDispose<String?>((ref) async {
      const platform = MethodChannel('citymate/notifications');
      try {
        final zone = await platform
            .invokeMethod<String>('timeZone')
            .timeout(const Duration(seconds: 3));
        if (zone == 'GMT') return 'UTC';
        return zone != null && QuietHours._validZone(zone) ? zone : null;
      } on Object {
        return null;
      }
    });

/// Wall-clock minutes in the saved time zone. Only the server decides whether
/// a real delivery instant falls inside this interval.
@immutable
class QuietHours {
  const QuietHours({
    this.enabled = false,
    this.startMinute = 22 * 60,
    this.endMinute = 8 * 60,
    this.timeZone = turkey,
  });

  factory QuietHours.fromJson(Map<String, dynamic> json) {
    final hours = QuietHours(
      enabled: json['enabled'] as bool,
      startMinute: json['start_minute'] as int,
      endMinute: json['end_minute'] as int,
      timeZone: json['time_zone'] as String,
    );
    if (!hours.valid) throw const FormatException('Invalid quiet hours');
    return hours;
  }

  static const turkey = 'Europe/Istanbul';
  // The server also verifies membership in its IANA time zone database.
  static final _region = RegExp(r'^[A-Za-z]+(?:/[A-Za-z0-9_+-]+)+$');
  static bool _validZone(String zone) =>
      zone == 'UTC' || (zone.length <= 128 && _region.hasMatch(zone));

  final bool enabled;
  final int startMinute;
  final int endMinute;
  final String timeZone;

  bool get valid =>
      startMinute >= 0 &&
      startMinute < 1440 &&
      endMinute >= 0 &&
      endMinute < 1440 &&
      startMinute != endMinute &&
      _validZone(timeZone);
  bool get crossesMidnight => startMinute > endMinute;

  static String _two(int value) => value.toString().padLeft(2, '0');
  static String _label(int minutes) =>
      '${_two(minutes ~/ 60)}:${_two(minutes % 60)}';
  String get startLabel => _label(startMinute);
  String get endLabel => _label(endMinute);

  QuietHours copyWith({
    bool? enabled,
    int? startMinute,
    int? endMinute,
    String? timeZone,
  }) => QuietHours(
    enabled: enabled ?? this.enabled,
    startMinute: startMinute ?? this.startMinute,
    endMinute: endMinute ?? this.endMinute,
    timeZone: timeZone ?? this.timeZone,
  );

  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'start_minute': startMinute,
    'end_minute': endMinute,
    'time_zone': timeZone,
  };

  @override
  bool operator ==(Object other) =>
      other is QuietHours &&
      other.enabled == enabled &&
      other.startMinute == startMinute &&
      other.endMinute == endMinute &&
      other.timeZone == timeZone;

  @override
  int get hashCode => Object.hash(enabled, startMinute, endMinute, timeZone);
}
