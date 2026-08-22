import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// How much visual work this device has earned the right to do.
///
/// CLAUDE.md §1.9 asks for "kademeli düşürme" — rich motion on hardware
/// that can carry it, a simpler version on hardware that cannot — and it
/// rules out the two easy ways to fake it. Guessing from the model name is
/// a lookup table that is wrong the day it ships. Guessing from screen
/// density says a cheap 1080p phone is a fast one. The only honest input is
/// what the device is *actually* doing with the frames it is being given,
/// which is what [PerformanceGovernor] measures.
enum PerformanceTier {
  /// Everything: video backdrop playing, blurred, with grain over it.
  full,

  /// The video still plays; the full-screen blur and the grain come off.
  /// Those are the two per-frame GPU costs, and they are the two things
  /// nobody looks at directly.
  reduced,

  /// One frame of the video, held still. Identical to what the reduced-
  /// motion accessibility setting produces, reached from the other side.
  minimal
  ;

  bool get playsVideo => this != PerformanceTier.minimal;
  bool get blursBackdrop => this == PerformanceTier.full;
  bool get drawsGrain => this == PerformanceTier.full;
}

/// Watches raster times and steps [tier] down when the device cannot keep
/// up.
///
/// It only ever steps **down**. A governor that recovers would oscillate:
/// dropping the blur makes frames cheap, cheap frames look like headroom,
/// headroom puts the blur back, and the user watches the background change
/// its mind every few seconds. Downgrading once per launch is not a
/// limitation of this design, it is the design.
///
/// Sampling starts after [_warmupFrames] because the first frames of any
/// screen include shader compilation and texture upload, which are one-off
/// costs and not evidence of a slow phone.
class PerformanceGovernor extends ChangeNotifier {
  PerformanceGovernor() {
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
  }

  /// Frames ignored before judging anything.
  static const int _warmupFrames = 30;

  /// Frames considered per verdict.
  static const int _windowFrames = 60;

  /// A raster pass longer than this missed a 60Hz frame. Compared against
  /// raster duration alone rather than total frame time: build/layout cost
  /// belongs to the widget tree, and stripping the backdrop's blur would
  /// not fix it.
  static const Duration _budget = Duration(milliseconds: 16);

  /// How many of the window's frames may blow the budget before the tier
  /// drops. One late frame is a garbage collection; a quarter of them is a
  /// device that cannot do this.
  static const double _failureRatio = 0.25;

  PerformanceTier _tier = PerformanceTier.full;
  PerformanceTier get tier => _tier;

  int _seen = 0;
  int _sampled = 0;
  int _late = 0;
  bool _disposed = false;

  void _onTimings(List<FrameTiming> timings) {
    if (_disposed || _tier == PerformanceTier.minimal) return;

    for (final timing in timings) {
      _seen++;
      if (_seen <= _warmupFrames) continue;

      _sampled++;
      if (timing.rasterDuration > _budget) _late++;

      if (_sampled < _windowFrames) continue;

      final missed = _late / _sampled;
      _sampled = 0;
      _late = 0;
      if (missed <= _failureRatio) continue;

      _tier = switch (_tier) {
        PerformanceTier.full => PerformanceTier.reduced,
        PerformanceTier.reduced => PerformanceTier.minimal,
        PerformanceTier.minimal => PerformanceTier.minimal,
      };
      // Deferred: a timings callback runs inside the frame pipeline, and
      // calling notifyListeners here rebuilds widgets during a phase that
      // forbids it.
      scheduleMicrotask(() {
        if (!_disposed) notifyListeners();
      });
      return;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    super.dispose();
  }
}

/// Puts one [PerformanceGovernor] above the app so every screen reaches the
/// same verdict, and rebuilds its dependents when the verdict changes.
class PerformanceScope extends StatefulWidget {
  const PerformanceScope({required this.child, super.key});

  final Widget child;

  /// The tier in force, or [PerformanceTier.full] when no scope is
  /// installed — which is the case in widget tests, and is the right
  /// default there: a test should exercise the full-fat path.
  static PerformanceTier of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_PerformanceInherited>();
    return scope?.tier ?? PerformanceTier.full;
  }

  @override
  State<PerformanceScope> createState() => _PerformanceScopeState();
}

class _PerformanceScopeState extends State<PerformanceScope> {
  late final PerformanceGovernor _governor = PerformanceGovernor()
    ..addListener(_onTierChanged);

  void _onTierChanged() => setState(() {});

  @override
  void dispose() {
    _governor
      ..removeListener(_onTierChanged)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _PerformanceInherited(tier: _governor.tier, child: widget.child);
  }
}

class _PerformanceInherited extends InheritedWidget {
  const _PerformanceInherited({required this.tier, required super.child});

  final PerformanceTier tier;

  @override
  bool updateShouldNotify(_PerformanceInherited oldWidget) =>
      oldWidget.tier != tier;
}
