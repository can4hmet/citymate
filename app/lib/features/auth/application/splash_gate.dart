import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the launch sequence has finished playing.
///
/// **Start-up is usually faster than the animation, which is the problem
/// this solves.** The stored session resolves in a frame or two, so the
/// router would redirect off the splash before the first transit line had
/// finished drawing — the sequence would exist in the code and never once
/// be seen on a device. The redirect therefore waits for two things: the
/// session to resolve *and* this gate to open.
///
/// It only ever moves one way. A gate that could close again would send
/// someone back to a launch screen mid-session, and nothing in the app has
/// a reason to ask for that.
///
/// Not `autoDispose`: the splash widget is gone by the time the next route
/// builds, and disposing with it would reset the flag and bounce the user
/// straight back to the splash.
final splashGateProvider = NotifierProvider<SplashGate, bool>(SplashGate.new);

class SplashGate extends Notifier<bool> {
  @override
  bool build() => false;

  void open() => state = true;
}
