import 'dart:async';

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/backdrop/aurora_mesh.dart';
import 'package:citymate/design_system/components/surfaces/glass_surface.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/presentation/widgets/alternative_sign_in.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The shell every auth screen sits in: one glass panel floating in the
/// middle of a moving field of colour.
///
/// Three earlier versions are worth recording, because each failed for its
/// own reason and this one exists to avoid all three.
///
/// 1. Glass cards over a coloured mesh, everywhere. Body text sat on the
///    moving field itself and stopped being comfortable to read, and glass
///    was applied to surfaces that were not floating over anything.
/// 2. A flat opaque page with a small coloured band at the top. Readable,
///    and with no presence at all.
/// 3. A tall solid-blue hero with a white sheet rising into it. Better,
///    but it was the same blue block on every screen, and one block was
///    doing the work colour should be doing across the whole surface.
///
/// What is here now: the colour is the *entire background* and it never
/// stops moving, and every word sits on one pane of glass in front of it.
/// That fixes what version 1 got wrong — text is not on the moving field,
/// it is on a pane over the moving field — while giving the screen the
/// presence version 2 lacked. The panel is what makes the motion
/// affordable: because nothing is read directly against the mesh, the mesh
/// is free to be as colourful as it likes.
///
/// The glass is [GlassSurface], which carries a rim and a refracted top
/// edge rather than being blur alone, and which drops to an opaque fill
/// under the high-contrast accessibility setting.
///
/// Three guarantees per screen:
///
/// * **Keyboard.** The panel sits in a scroll view whose viewport shrinks
///   with `viewInsets`, so a focused field is never left under the
///   keyboard.
/// * **Line length.** The panel is capped at 460 logical pixels.
/// * **Escape.** Every auth screen can be left.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    required this.title,
    required this.subtitle,
    required this.children,
    super.key,
    this.onBack,
    this.footer,
  });

  final String title;

  /// One plain sentence saying what this screen is for. Auth screens are
  /// where people are most likely to be unsure, and a title alone rarely
  /// answers "what happens if I do this".
  final String subtitle;

  final List<Widget> children;

  /// Null means "use the normal back behaviour". Screens that need to
  /// leave the auth flow entirely — verify-email, opened straight from a
  /// deep link with nothing to pop — pass their own.
  final VoidCallback? onBack;

  /// Sits under the panel, on the mesh: the switch-flow link ("Hesabın yok
  /// mu? Kayıt ol"). Outside the glass because it belongs to the screen
  /// rather than to the form, and because keeping it out leaves the panel
  /// holding exactly one task.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onBackPressed = onBack ?? () => Navigator.of(context).maybePop();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // The mesh runs under the status bar. In light mode its pastels are
      // bright enough that the platform's dark glyphs are the readable
      // choice; in dark mode they have to be light. Following the theme is
      // right here precisely because the mesh follows it too.
      value: (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
          ),
      child: Scaffold(
        backgroundColor: colors.background,
        body: Stack(
          fit: StackFit.expand,
          children: [
            const AuroraMesh(),
            SafeArea(
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(left: AppSpacing.space2),
                      child: _BackButton(onBack: onBackPressed),
                    ),
                  ),
                  Expanded(
                    // LayoutBuilder plus a minHeight, rather than a bare
                    // Center: a Center inside a scroll view sizes itself to
                    // its child, so it centres horizontally and does
                    // nothing at all vertically. The panel was sitting
                    // against the top of the screen with the whole page
                    // empty below it.
                    child: LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.space2,
                          AppSpacing.space1,
                          AppSpacing.space2,
                          AppSpacing.space2,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            // Minus the padding this scroll view adds, so
                            // a panel that exactly fits does not push the
                            // page into scrolling by 24px.
                            minHeight:
                                constraints.maxHeight -
                                AppSpacing.space1 -
                                AppSpacing.space2,
                          ),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                maxWidth: 460,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  GlassSurface(
                                    borderRadius: AppRadii.sheet,
                                    padding: const EdgeInsets.all(
                                      AppSpacing.space3,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        // Mark, then title, then one line,
                                        // all centred. A left-aligned
                                        // heading is right for a page; a
                                        // panel is an object, and an object
                                        // with its heading shoved into one
                                        // corner reads as a page that got
                                        // cropped.
                                        const Center(child: AuthBrandMark()),
                                        const SizedBox(
                                          height: AppSpacing.space2,
                                        ),
                                        Text(
                                          title,
                                          textAlign: TextAlign.center,
                                          style: AppTextStyles.display.copyWith(
                                            color: colors.textPrimary,
                                            fontSize: 28,
                                            height: 1.12,
                                          ),
                                        ),
                                        const SizedBox(height: AppSpacing.half),
                                        Text(
                                          subtitle,
                                          textAlign: TextAlign.center,
                                          style: AppTextStyles.bodySmall
                                              .copyWith(
                                                color: colors.textSecondary,
                                                height: 1.45,
                                              ),
                                        ),
                                        const SizedBox(
                                          height: AppSpacing.space3,
                                        ),
                                        // Staggered rather than all at once: the
                                        // form assembles as the panel settles, so
                                        // the entrance reads as one movement.
                                        for (
                                          var i = 0;
                                          i < children.length;
                                          i++
                                        )
                                          _StaggeredEntry(
                                            index: i,
                                            child: children[i],
                                          ),
                                      ],
                                    ),
                                  ),
                                  if (footer != null) ...[
                                    const SizedBox(height: AppSpacing.space2),
                                    footer!,
                                  ],
                                  const SizedBox(height: AppSpacing.space2),
                                  const SecurityNote(),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Its own small pane, for the same reason the form has one: it floats
/// over a field whose colour is different every second, and a bare icon
/// would keep disappearing into it.
class _BackButton extends StatelessWidget {
  const _BackButton({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return SizedBox(
      width: 48,
      height: 48,
      child: GlassSurface(
        borderRadius: AppRadii.pill,
        child: IconButton(
          onPressed: onBack,
          icon: const Icon(AppIcons.back),
          color: colors.textPrimary,
          tooltip: 'Geri',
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
  const _StaggeredEntry({required this.index, required this.child});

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

    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      return;
    }
    final delay = Duration(
      milliseconds: 80 + (widget.index * 55).clamp(0, 400),
    );
    // A Timer, not Future.delayed: a bare delayed Future has no cancel, so
    // if a screen is popped mid-stagger the callback still fires into a
    // disposed State later, and the pending timer alone fails the test
    // harness's "no leftover work" invariant.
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
            offset: Offset(0, (1 - t) * 16),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}
