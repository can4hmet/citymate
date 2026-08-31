import 'dart:async';

import 'package:flutter/foundation.dart';

/// Drives a short, one-time, timed walk through a slide's tappable items —
/// a demo playing itself, then handing over — shared by the two intro
/// slides whose selection can auto-advance: the pins on the places map and
/// the badges on the network map.
///
/// **Why this exists.** Both slides teach "you can tap this" by tapping
/// nothing — the first pin or line just sits there selected until someone
/// discovers the gesture on their own. Onboarding is not the place to
/// assume that discovery; showing the slide select through its own items
/// once, on arrival, says what it does before anyone is asked to do
/// anything.
///
/// **It runs once, and a real tap always wins.** The tour plays through
/// every item a single time and stops on the last one — a video, not a
/// loop nobody asked to keep watching (§1.9 does not count an animation
/// nobody is looking at as free). [stop] is called the moment a genuine
/// tap comes in, so the tour never fights a person who has already worked
/// out the gesture for themselves, during the pass or after it.
class SlideAutoplay {
  SlideAutoplay({
    required this.itemCount,
    required this.onStep,
    this.interval = const Duration(milliseconds: 1600),
  });

  final int itemCount;
  final ValueChanged<int> onStep;
  final Duration interval;

  Timer? _timer;
  bool _played = false;

  /// Starts the tour the first time the slide holding it becomes the one
  /// being looked at. Every later call is a no-op — including a call after
  /// the slide is left and revisited, since a tour that replays itself on
  /// every return stops teaching and starts repeating. Skipped entirely
  /// under reduced motion, where an unattended sequence of selection
  /// changes is exactly the automatic movement that setting exists to
  /// remove.
  void start({required bool reducedMotion}) {
    if (_played || reducedMotion || itemCount <= 1) return;
    _played = true;
    var step = 0;
    _timer = Timer.periodic(interval, (timer) {
      step += 1;
      if (step >= itemCount) {
        timer.cancel();
        return;
      }
      onStep(step);
    });
  }

  /// Cancels a tour in progress — called both when the slide is swiped
  /// away mid-tour and when a real tap arrives. Either way [start] has
  /// already flipped [_played], so this instance never restarts it: a
  /// slide left partway through its demo does not repeat it on return,
  /// and a slide someone has already tapped is not one that still owes
  /// them a demo.
  void stop() => _timer?.cancel();

  void dispose() => _timer?.cancel();
}
