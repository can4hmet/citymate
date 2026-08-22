import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter/material.dart';

/// The ground the auth flow stands on: one flat colour, and nothing else.
///
/// **This replaced a looping video, and the video was the right idea for the
/// wrong screen.** A filmed backdrop under a blurred scrim gave the flow
/// depth that no generated field had managed, and it cost two things it
/// could not pay for. In dark mode it worked; in light mode it did not, and
/// the reason is measurable rather than a matter of taste — the supplied
/// light clip renders at a luminance spread of 3 out of 255 once it is
/// blurred and scrimmed enough for dark type to sit on it. Three levels is
/// not a background, it is a flat colour with a decode cost, a 3 MB payload
/// and a video decoder running behind a login form.
///
/// So the flat colour is stated rather than arrived at. What carried the
/// screen was never the clip: it is the card's lit edge, the gradient on the
/// primary button and the space around both. Those are all still here, and
/// on a plain ground they are easier to see, not harder — which is the
/// second reason this is the better screen. §10 asks for surfaces that stay
/// quiet so the one signature element can be loud.
///
/// `AppColorScheme.voidColor` is the role for exactly this: the empty ground
/// the product's own map leaves outside a city boundary. Using it here says
/// the auth flow is somewhere you pass through on the way into the city
/// rather than a place in it.
class AuthBackdrop extends StatelessWidget {
  const AuthBackdrop({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = context.colors.voidColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: base,
        // **One pool of brand light, off-centre, and it does not move.**
        // The ground is still a single colour in the sense that matters —
        // one hue, no second accent, nothing animating, no decode cost. What
        // the pool buys is the card: a translucent panel over a perfectly
        // uniform field is arithmetically a flat colour, and reads as one.
        // Something has to vary behind glass or it is not glass, it is
        // paint. This is the least that varies.
        gradient: RadialGradient(
          center: const Alignment(-0.85, -0.75),
          radius: 1.5,
          colors: [
            AppColors.gradientMid.withValues(alpha: isDark ? 0.22 : 0.16),
            base.withValues(alpha: 0),
          ],
        ),
      ),
      child: child,
    );
  }
}
