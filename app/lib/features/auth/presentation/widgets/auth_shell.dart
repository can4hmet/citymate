import 'dart:async';

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/components/backdrop/auth_backdrop.dart';
import 'package:citymate/design_system/components/controls/brand_ring.dart';
import 'package:citymate/design_system/components/surfaces/aurora_card.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The shell every auth screen sits in: a moving ground, a floating brand
/// lockup, one card holding the form, and a line under it pointing at the
/// other flow.
///
/// Five earlier versions are recorded here because each failed for its own
/// reason and this one exists to avoid all five.
///
/// 1. Glass cards over a coloured mesh, everywhere. Body text sat on the
///    moving field itself and stopped being comfortable to read.
/// 2. A flat opaque page with a small coloured band at the top. Readable,
///    with no presence at all.
/// 3. A tall solid-blue hero with a white sheet rising into it. Better, and
///    it was the same blue block on every screen.
/// 4. One glass panel floating in a full-screen drifting colour mesh. Five
///    pastel blobs belonging to no particular app, colour spent as pure
///    decoration against §10, and a pane of glass with nothing behind it
///    worth refracting.
/// 5. A brand band at the top with the form on an opaque sheet rising into
///    it. Solid, correct, and completely still — the product's own §1.5
///    asks for an interface that feels alive and this one never moved.
///
/// 6. The same card over a looping video. It worked in dark mode and it
///    could not be made to work in light: the supplied light clip survives
///    the scrim that dark type needs at a luminance spread of three levels
///    out of 255, which is a flat colour with a decoder attached.
///
/// What is here now is version 6 without the clip — one flat ground, and the
/// card carrying everything. See [AuthBackdrop] for why the ground is
/// stated rather than filmed, and [AuroraCard] for the one piece of
/// deliberate show.
///
/// Four guarantees per screen:
///
/// * **One screen.** The card is not in a page-length scroll. It gets the
///   middle of the viewport, the footer sits under it, and on every device
///   above the §1.9 floor the whole thing fits without moving. Scrolling
///   engages only when it genuinely cannot — a 320px screen, an enlarged
///   text scale, an open keyboard — because clipping a consent checkbox is
///   not an acceptable alternative.
/// * **Keyboard.** The lockup above the card folds away on focus, which is
///   what buys the room back.
/// * **Line length.** The card is capped at 440 logical pixels and centred.
/// * **Escape.** Every auth screen can be left, in every state.
class AuthShell extends StatelessWidget {
  const AuthShell({
    required this.title,
    required this.subtitle,
    required this.children,
    super.key,
    this.eyebrow,
    this.onBack,
    this.backLabel,
    this.outerBack,
    this.secondary,
    this.footer,
    this.footnote,
    this.trailing,
  });

  /// A short uppercase line above the title, naming the flow rather than
  /// the step. Optional: on a screen that is the only step there is
  /// nothing for it to name, and an eyebrow that repeats the title is
  /// worse than none.
  final String? eyebrow;

  final String title;

  /// One plain sentence saying what this screen is for. Auth is where
  /// people are most likely to be unsure, and a title alone rarely answers
  /// "what happens if I do this".
  final String subtitle;

  final List<Widget> children;

  /// The card's own leading control: a left arrow inside the panel.
  ///
  /// **This is a flow control, not a stack control.** It answers "where does
  /// this screen sit in the sequence" — sign-up's arrow goes to sign-in
  /// whether or not sign-in is on the navigation stack. For "undo the last
  /// push" see [outerBack]; a screen can carry both, and sign-up does.
  ///
  /// Null means **there is no such control on this screen**, not "use the
  /// default".
  ///
  /// It used to mean the latter, and the default was `maybePop`, which on a
  /// screen with nothing to pop is a button that does nothing — §1.6 rules
  /// that out. Every screen now states its own answer, and sign-in is the
  /// one that sometimes answers null: arriving from the first-run flow there
  /// is no "back" that means anything, and the guest door in the opposite
  /// corner is already the way out. Arriving from inside the app there is,
  /// and it appears.
  final VoidCallback? onBack;

  /// A word beside the card's arrow, when the arrow leads somewhere with a
  /// name. Sign-up's says "Giriş yapın", because an arrow alone does not
  /// say *which* screen is behind it and that is the whole information.
  final String? backLabel;

  /// The arrow that floats above the card, at the top-left of the screen.
  ///
  /// **Exactly one meaning: leave the auth flow and go back into the app.**
  /// Not "pop one route" — on sign-up that stepped back to sign-in, which
  /// is a move within the flow and is what the card's own control is for.
  /// Two arrows that both point backwards but land in different places is
  /// the kind of thing nobody can predict without trying it.
  ///
  /// Present only when there is an app to go back to. Arriving from the
  /// first-run flow there is not, and an arrow pointing at nothing is worse
  /// than no arrow. It sits outside the panel because it belongs to the
  /// app's navigation rather than to this form; the control that belongs to
  /// the form is already inside.
  final VoidCallback? outerBack;

  /// The other ways in — the rule and the provider tiles — held at the
  /// bottom of the card, under the form rather than beside it.
  final Widget? secondary;

  /// The line under the card: the switch-flow link. Outside the card on
  /// purpose. It is not part of the form, and putting it inside made the
  /// card's bottom edge arrive after a sentence that reads like an
  /// afterthought.
  final Widget? footer;

  /// An extra line under the footer. Only sign-up uses it, for the
  /// encryption note — the screen where somebody hands over data for the
  /// first time is the one place that sentence earns its space.
  final Widget? footnote;

  /// Top-right action on the card's own header row, beside the back
  /// control. Never floating on the backdrop: an escape hatch that belongs
  /// to this form belongs inside the panel the form is in.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final viewportHeight = MediaQuery.sizeOf(context).height;

    // Folded by a short screen as well as by the keyboard. §1.9 asks for
    // the rich version to step down on hardware that cannot carry it, and
    // 96px of lockup is not affordable on a 568px-tall screen.
    final compact = keyboardOpen || viewportHeight < 620;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Follows the theme, unlike the version that came before: the status
      // bar now sits on the backdrop, and the backdrop is dark in dark mode
      // and pale in light mode. The old shell put a deep blue band up there
      // in both themes, which is why it forced light glyphs in both.
      value: (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
          ),
      child: Scaffold(
        backgroundColor: colors.voidColor,
        // The backdrop must not move when the keyboard opens — a video
        // being letterboxed live is the most distracting thing a keyboard
        // could possibly do. The scroll view inside handles the inset.
        resizeToAvoidBottomInset: false,
        body: AuthBackdrop(
          child: SafeArea(
            child: Stack(
              children: [
                Positioned.fill(
                  child: _Body(
                    eyebrow: eyebrow,
                    title: title,
                    subtitle: subtitle,
                    compact: compact,
                    keyboardInset: MediaQuery.viewInsetsOf(context).bottom,
                    onBack: onBack,
                    backLabel: backLabel,
                    secondary: secondary,
                    footer: footer,
                    footnote: footnote,
                    trailing: trailing,
                    children: children,
                  ),
                ),
                if (outerBack != null)
                  Positioned(
                    left: 10,
                    top: 6,
                    child: CardIconButton(
                      icon: AppIcons.back,
                      semanticLabel: 'Geri',
                      onPressed: outerBack,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.compact,
    required this.keyboardInset,
    required this.onBack,
    required this.backLabel,
    required this.secondary,
    required this.footer,
    required this.footnote,
    required this.trailing,
    required this.children,
  });

  final String? eyebrow;
  final String title;
  final String subtitle;
  final bool compact;
  final double keyboardInset;
  final VoidCallback? onBack;
  final String? backLabel;
  final Widget? secondary;
  final Widget? footer;
  final Widget? footnote;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // The keyboard inset is applied here rather than by the Scaffold,
        // so only this column shrinks and the backdrop behind it does not.
        final available = (constraints.maxHeight - keyboardInset).clamp(
          0.0,
          constraints.maxHeight,
        );
        return SingleChildScrollView(
          // Clamping rather than bouncing: a form that springs when there
          // is nothing to scroll reads as broken.
          physics: const ClampingScrollPhysics(),
          padding: EdgeInsets.only(bottom: keyboardInset),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: available),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Padding(
                  // **The same top on both screens, arrow or no arrow.**
                  // Padding the column clear of the floating control pushed
                  // the mark 38px down whenever one was present, so the two
                  // screens a person moves between most did not agree on
                  // where the brand sat. The arrow is centred in the left
                  // margin and the lockup is centred in the page, so they
                  // share the row without ever meeting.
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
                  // **Top-aligned, not centred.** Centring puts a tall card
                  // higher up the screen than a short one, so sign-in and
                  // sign-up — the two screens a person moves between most —
                  // did not line up with each other and the whole page
                  // appeared to jump. Anchored to the top they share a
                  // baseline, and the slack collects at the bottom where
                  // nobody is reading. It is also what stops sign-in
                  // scrolling: centring reserved space above the card that
                  // the card then had to be scrolled to reach.
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _BrandLockup(collapsed: compact),
                      AuroraCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (onBack != null || trailing != null) ...[
                              _CardHeader(
                                onBack: onBack,
                                backLabel: backLabel,
                                trailing: trailing,
                              ),
                              const SizedBox(height: 14),
                            ],
                            _Heading(
                              eyebrow: eyebrow,
                              title: title,
                              subtitle: subtitle,
                            ),
                            const SizedBox(height: 18),
                            // Staggered rather than all at once: the form
                            // assembles as the card settles, so the
                            // entrance reads as one movement rather than
                            // as several things appearing.
                            for (var i = 0; i < children.length; i++)
                              _StaggeredEntry(
                                // The child's own key, carried up onto the
                                // wrapper. Without it the wrapper is the
                                // unkeyed sibling Flutter matches by
                                // position, and keying the field inside it
                                // achieves nothing: a notice appearing at
                                // the top of the form still shifts every
                                // row down one element.
                                key: children[i].key,
                                index: i + 1,
                                child: children[i],
                              ),
                            if (secondary != null) ...[
                              const SizedBox(height: 18),
                              _StaggeredEntry(
                                index: children.length + 1,
                                child: secondary!,
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (footer != null || footnote != null) ...[
                        const SizedBox(height: 14),
                        ?footer,
                        if (footnote != null) ...[
                          const SizedBox(height: 12),
                          footnote!,
                        ],
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The mark and wordmark above the card.
///
/// **The monochrome mark, not the full-colour one.** §10 is explicit about
/// why: the pin in the CityMate mark is negative space, so on anything but
/// a pale flat ground the hole fills with whatever is behind it and the pin
/// disappears. Over a moving clip that is guaranteed. The silhouette
/// version is drawn in the surface's own on-colour, which puts the hole
/// back.
class _BrandLockup extends StatelessWidget {
  const _BrandLockup({required this.collapsed});

  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AnimatedSize(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      alignment: Alignment.bottomCenter,
      child: collapsed
          ? const SizedBox(width: double.infinity, height: 8)
          : Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Column(
                children: [
                  Image.asset(
                    'assets/brand/mark_mono.png',
                    height: 38,
                    color: colors.textPrimary,
                    semanticLabel: 'CityMate',
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'CityMate',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.heading.copyWith(
                      color: colors.textPrimary,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  // **Padded left by exactly the letter spacing.** Flutter
                  // puts the tracking after every character including the
                  // last, so a centred run of tracked-out capitals measures
                  // 2.4px wider than the glyphs it contains and lands half
                  // that far left of true centre. Every wordmark set this
                  // way has the same lean; the fix is to give the trailing
                  // space back to the leading edge rather than to nudge by
                  // eye.
                  Padding(
                    padding: const EdgeInsets.only(left: 2.4),
                    child: Text(
                      'ŞEHİR REHBERİ',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: colors.textTertiary,
                        letterSpacing: 2.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

/// Back on the left, the optional escape on the right, on the card's first
/// line — rather than floating over the backdrop above it.
class _CardHeader extends StatelessWidget {
  const _CardHeader({
    required this.onBack,
    required this.backLabel,
    required this.trailing,
  });

  final VoidCallback? onBack;
  final String? backLabel;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final back = onBack;
    final label = backLabel;
    return Row(
      children: [
        if (back != null && label != null)
          // Pulled left by the control's own tap padding, so the arrow
          // starts on the same vertical as the eyebrow, the title and every
          // field label under it. Inset by 12 it read as a nested item
          // rather than as the first line of the card.
          Flexible(
            child: Transform.translate(
              offset: const Offset(-12, 0),
              child: CardTextAction(
                label: label,
                icon: AppIcons.back,
                iconLeads: true,
                onPressed: back,
              ),
            ),
          )
        else if (back != null)
          CardIconButton(
            icon: AppIcons.back,
            semanticLabel: 'Geri',
            onPressed: back,
          )
        else
          // Holds the row at the height it would have had, so a screen
          // without a back control does not sit its title 42px higher than
          // every other screen in the flow.
          const SizedBox(height: 42),
        if (trailing != null) const Spacer(),
        ?trailing,
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
  });

  final String? eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (eyebrow != null) ...[
          // A short gradient tick before the eyebrow: the same three brand
          // stops as the button under it, at the smallest size they can be
          // read at. It is the one mark tying the top of the card to the
          // bottom.
          Row(
            children: [
              Container(
                width: 18,
                height: 3,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  gradient: const LinearGradient(
                    colors: [AppColors.gradientTop, AppColors.gradientBottom],
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Flexible(
                child: Text(
                  eyebrow!.toUpperCase(),
                  style: AppTextStyles.labelSmall.copyWith(
                    color: colors.textTertiary,
                    letterSpacing: 1.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        Text(
          title,
          style: AppTextStyles.display.copyWith(
            color: colors.textPrimary,
            fontSize: 30,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: AppTextStyles.bodySmall.copyWith(
            color: colors.textSecondary,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}

/// The card's own top-left control.
///
/// **Not glass, and it used to be.** It floated on the backdrop with a
/// blur behind it, which is the one case §10 permits glass for — and it
/// also left the way out sitting 300px above the panel it belongs to,
/// attached to nothing. Inside the card it is unmistakably this form's back
/// button, and inside the card glass is forbidden outright: the card is
/// already a blurred surface, and a second one inside it costs another full
/// GPU pass to look identical.
class CardIconButton extends StatefulWidget {
  const CardIconButton({
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    super.key,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String semanticLabel;

  @override
  State<CardIconButton> createState() => _CardIconButtonState();
}

class _CardIconButtonState extends State<CardIconButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 110),
    reverseDuration: const Duration(milliseconds: 220),
  );

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = widget.onPressed != null;

    // The fill stays what it was; only the edge changes. A brand ring around
    // a quiet fill says "this is a control" without the control becoming a
    // second primary action beside the gradient button.
    final surface = BrandRing(
      shape: BoxShape.circle,
      enabled: enabled,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.surfaceMuted.withValues(alpha: isDark ? 0.7 : 0.9),
        ),
        child: Center(
          child: Icon(
            widget.icon,
            size: 19,
            color: enabled ? colors.textPrimary : colors.textTertiary,
          ),
        ),
      ),
    );

    // A container, so the label forms a semantics node of its own rather
    // than merging into whichever ancestor node happens to exist above it —
    // which is both what a screen reader needs and what makes the control
    // findable by name.
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      container: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => enabled ? unawaited(_press.forward()) : null,
        onTapUp: (_) => unawaited(_press.reverse()),
        onTapCancel: () => unawaited(_press.reverse()),
        onTap: enabled
            ? () {
                unawaited(HapticFeedback.lightImpact());
                widget.onPressed!.call();
              }
            : null,
        child: AnimatedBuilder(
          animation: _press,
          builder: (context, child) => Transform.scale(
            scale: 1 - 0.09 * Curves.easeOut.transform(_press.value),
            child: child,
          ),
          child: SizedBox(width: 42, height: 42, child: surface),
        ),
      ),
    );
  }
}

/// A word-and-glyph control on the card's header row.
///
/// Not a [CardIconButton] with a label bolted on: an escape hatch that
/// reads as a word ("Misafir") is understood at a glance and an unfamiliar
/// glyph is not, and this is the one control on the screen whose meaning
/// nobody should have to work out.
///
/// **Bordered, and only bordered.** Set as bare text these read as captions
/// rather than as things to press — the same problem a link has in the
/// middle of a paragraph. A ring in the brand's light blue makes them
/// controls; a fill would make them buttons, and there is already exactly
/// one button on each of these screens.
class CardTextAction extends StatelessWidget {
  const CardTextAction({
    required this.label,
    required this.icon,
    required this.onPressed,
    super.key,
    this.iconLeads = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  /// Puts the glyph before the word rather than after it. True for a
  /// backward action, where the arrow is what the eye reads first and the
  /// word only names the destination; false for a forward one, where the
  /// word is the subject and the arrow is the push.
  final bool iconLeads;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = onPressed != null;
    final color = enabled ? colors.textPrimary : colors.textTertiary;

    return Semantics(
      button: true,
      enabled: enabled,
      container: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        // **The ring hugs the label; the tap target does not.** What was
        // oversized here was never the type — it was the frame, which
        // carried 13px of padding on each side plus a 38px height, so a
        // two-word control took the width of a button and sat in the card's
        // first line at nearly the weight of the submit button at the foot
        // of it. That inverts the screen: the way *out* of a form must not
        // compete with the way through it.
        //
        // So the type is what it always was and the box around it is close
        // to it. The 44px touch floor §1.6 asks for is met by the row the
        // ring sits in rather than by the ring, which is what lets the ring
        // be this tight without the control becoming hard to hit.
        child: SizedBox(
          height: 44,
          child: Center(
            widthFactor: 1,
            child: BrandRing(
              borderRadius: BorderRadius.circular(999),
              enabled: enabled,
              // **No `alignment` on this Container.** Setting one wraps the
              // child in an Align, and an Align given loose constraints
              // expands to fill them — so the ring stretched to the width of
              // the whole header row and left the label marooned in the
              // middle of it, which is what looked like enormous padding.
              // The Row below is already min-size and already centres its
              // children vertically against the fixed height.
              child: SizedBox(
                height: 34,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (iconLeads) ...[
                        Icon(icon, size: 16, color: color),
                        const SizedBox(width: 6),
                      ],
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmall
                              .weighted(FontWeight.w700)
                              .copyWith(color: color),
                        ),
                      ),
                      if (!iconLeads) ...[
                        const SizedBox(width: 5),
                        Icon(icon, size: 15, color: color),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fades and lifts one form row into place, offset by its position.
///
/// Each row waits 55ms longer than the one above it, capped so a long form
/// does not end up with a visibly late last field. Skipped entirely under
/// reduced motion — an entrance animation is exactly what that setting is
/// asking to be spared.
class _StaggeredEntry extends StatefulWidget {
  const _StaggeredEntry({required this.index, required this.child, super.key});

  final int index;
  final Widget child;

  @override
  State<_StaggeredEntry> createState() => _StaggeredEntryState();
}

class _StaggeredEntryState extends State<_StaggeredEntry>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  bool _started = false;
  Timer? _delayTimer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    if (context.reducedMotion) {
      _controller.value = 1;
      return;
    }
    final delay = Duration(
      milliseconds: 90 + (widget.index * 55).clamp(0, 420),
    );
    // A Timer, not Future.delayed: a bare delayed Future has no cancel, so
    // popping a screen mid-stagger still fires the callback into a disposed
    // State later, and the pending timer alone fails the test harness's
    // "no leftover work" invariant.
    _delayTimer = Timer(delay, () {
      if (mounted) unawaited(_controller.forward());
    });
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(_controller.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 14),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}
