import 'dart:async';

import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:flutter/widgets.dart';

/// One entrance per page mount. Keep the same subtree when motion changes
/// so an active editor retains its focus and scroll position.
class SettingsEntrance extends StatefulWidget {
  const SettingsEntrance({required this.child, super.key});

  final Widget child;

  @override
  State<SettingsEntrance> createState() => _SettingsEntranceState();
}

class _SettingsEntranceState extends State<SettingsEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_entrance.isCompleted) return;
    if (context.reducedMotion) {
      _entrance.value = 1;
    } else if (_entrance.isDismissed) {
      unawaited(_entrance.forward());
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _entrance,
    child: widget.child,
    builder: (context, child) {
      final remaining = 1 - Curves.easeOut.transform(_entrance.value);
      return Opacity(
        opacity: 1 - .18 * remaining,
        child: Transform.translate(
          offset: Offset(0, 6 * remaining),
          child: child,
        ),
      );
    },
  );
}
