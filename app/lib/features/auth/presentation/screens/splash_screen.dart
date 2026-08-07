import 'dart:async';

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';

/// Shown only while the stored session is read out of secure storage.
///
/// Usually a single frame, occasionally a few hundred milliseconds on a
/// cold start when the Keystore has to be woken. It is deliberately not a
/// spinner in the middle of an empty screen (§1.2 lists that by name): it
/// is the wordmark on the app's own ground, so the transition into the
/// first real screen reads as the app arriving rather than a loader being
/// swapped out.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.voidColor,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'CityMate',
              style: AppTextStyles.display.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.space2),
            // A thin determinate-looking bar rather than a ring: it sits on
            // the baseline of the wordmark and reads as part of the mark.
            SizedBox(
              width: 96,
              height: 2,
              child: DecoratedBox(
                decoration: BoxDecoration(color: colors.hairline),
                child: const _SplashProgress(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SplashProgress extends StatefulWidget {
  const _SplashProgress();

  @override
  State<_SplashProgress> createState() => _SplashProgressState();
}

class _SplashProgressState extends State<_SplashProgress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // Honour "reduce motion": a repeating sweep is exactly the kind of
    // idle animation that setting exists to stop.
    if (!MediaQuery.disableAnimationsOf(context)) {
      unawaited(_controller.repeat());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return FractionallySizedBox(
          alignment: Alignment(_controller.value * 4 - 2, 0),
          widthFactor: 0.35,
          child: ColoredBox(color: colors.brand),
        );
      },
    );
  }
}
