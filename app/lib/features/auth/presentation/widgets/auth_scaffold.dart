import 'dart:async';

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/backdrop/mesh_field.dart';
import 'package:citymate/design_system/components/surfaces/glass_surface.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';

/// The shell every auth screen sits in.
///
/// Composition, rather than the banner-over-sheet arrangement this used to
/// be: a full-bleed [MeshField], the brand mark and an eyebrow label set
/// hard against the left margin, an oversized display title, and the form
/// itself on a glass card floating over the field with the background
/// still visible around and behind it. The old version put a bright
/// gradient banner on top and a flat opaque sheet below — two unrelated
/// halves with a hard seam between them, which is exactly what made it
/// read as a template.
///
/// The layout is deliberately asymmetric and top-weighted. Nothing is
/// centred except by accident: the eyebrow, title and card all hang off
/// the same left edge, which gives the eye one line to follow instead of
/// three centres to reconcile.
///
/// Three things it still guarantees per screen, unchanged from before:
///
/// * **Keyboard.** The body scrolls and bottom padding tracks
///   `viewInsets`, so a focused field is never left under the keyboard
///   (§1.6 item 7).
/// * **Line length.** Content is capped at 460 logical pixels.
/// * **Escape.** Every auth screen can be left.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    required this.title,
    required this.subtitle,
    required this.children,
    super.key,
    this.eyebrow,
    this.onBack,
    this.footer,
  });

  final String title;

  /// One plain sentence saying what this screen is for. Auth screens are
  /// where people are most likely to be unsure, and a title alone rarely
  /// answers "what happens if I do this".
  final String subtitle;

  /// Tiny uppercase label above the title — the top of the type scale's
  /// three-step hierarchy (label → display → body). Defaults to the
  /// product name, which is what most screens want.
  final String? eyebrow;

  final List<Widget> children;

  /// Null means "use the normal back behaviour". Screens that need to
  /// leave the auth flow entirely — verify-email, opened straight from a
  /// deep link with nothing to pop — pass their own.
  final VoidCallback? onBack;

  /// Pinned under the scroll area, above the keyboard. Holds the
  /// switch-flow link ("Hesabın yok mu? Kayıt ol") so it stays reachable
  /// without scrolling past the form.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final keyboardOpen = bottomInset > 0;

    return Scaffold(
      backgroundColor: colors.background,
      // The field is behind everything, including the status bar.
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Turned down while typing: a form being filled in wants the
          // colour out of the way, not competing with the field labels.
          MeshField(intensity: keyboardOpen ? 0.45 : 1.0),
          SafeArea(
            child: Column(
              children: [
                _TopBar(
                  onBack: onBack ?? () => Navigator.of(context).maybePop(),
                ),
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            AppSpacing.space3,
                            0,
                            AppSpacing.space3,
                            AppSpacing.space3 + bottomInset,
                          ),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 460),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (!keyboardOpen) ...[
                                    _Masthead(
                                      eyebrow: eyebrow ?? 'CITYMATE',
                                      title: title,
                                      subtitle: subtitle,
                                    ),
                                    const SizedBox(height: AppSpacing.space3),
                                  ],
                                  // The form sits on glass, over the field —
                                  // not on an opaque sheet that hides it.
                                  GlassSurface(
                                    borderRadius: AppRadii.cardLarge,
                                    tintOpacity: 0.34,
                                    padding: const EdgeInsets.all(
                                      AppSpacing.space3,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        if (keyboardOpen) ...[
                                          Text(
                                            title,
                                            style: AppTextStyles.heading
                                                .copyWith(
                                                  color: colors.textPrimary,
                                                ),
                                          ),
                                          const SizedBox(
                                            height: AppSpacing.space2,
                                          ),
                                        ],
                                        // Staggered rather than all at once
                                        // (§1.5): the form assembles as the
                                        // card settles, so the entrance reads
                                        // as one movement.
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
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (footer != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.space3,
                      0,
                      AppSpacing.space3,
                      AppSpacing.space2,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: footer,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Back control only — a glass pill so it reads as floating over the field
/// rather than sitting in a bar.
class _TopBar extends StatelessWidget {
  const _TopBar({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.space2),
        child: GlassSurface(
          borderRadius: AppRadii.pill,
          child: IconButton(
            onPressed: onBack,
            icon: const Icon(AppIcons.back),
            color: context.colors.textPrimary,
            tooltip: 'Geri',
          ),
        ),
      ),
    );
  }
}

/// Eyebrow, oversized title, supporting sentence — the three type sizes
/// that carry the whole hierarchy, all left-aligned to one edge.
class _Masthead extends StatelessWidget {
  const _Masthead({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
  });

  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Image.asset('assets/brand/mark.png', width: 22, height: 22),
            const SizedBox(width: AppSpacing.half),
            Flexible(
              child: Text(
                eyebrow,
                style: AppTextStyles.labelSmall.copyWith(
                  color: colors.textSecondary,
                  letterSpacing: 2.4,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.space2),
        Text(
          title,
          style: AppTextStyles.display.copyWith(
            color: colors.textPrimary,
            fontSize: 34,
            height: 1.1,
          ),
        ),
        const SizedBox(height: AppSpacing.space1),
        Text(
          subtitle,
          style: AppTextStyles.body.copyWith(
            color: colors.textSecondary,
            height: 1.5,
          ),
        ),
      ],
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
