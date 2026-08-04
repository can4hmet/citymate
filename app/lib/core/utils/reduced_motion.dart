import 'package:flutter/material.dart';

/// Central check for the system "reduce motion" accessibility setting
/// (iOS "Reduce Motion" / Android "Remove animations"), so every animated
/// widget checks the same flag instead of reading [MediaQuery] directly.
extension ReducedMotionContext on BuildContext {
  bool get reducedMotion => MediaQuery.of(this).disableAnimations;
}
