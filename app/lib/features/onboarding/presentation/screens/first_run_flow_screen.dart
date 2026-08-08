import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/design_system/components/backdrop/grain_overlay.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_gradients.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/onboarding/application/onboarding_controller.dart';
import 'package:citymate/features/onboarding/domain/onboarding_slide.dart';
import 'package:citymate/features/onboarding/presentation/widgets/onboarding_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

/// The whole first-run experience, as one screen with an internal
/// [PageView] rather than five separate routes.
///
/// Three informational slides, two permission-priming pages, then the
/// sign-in/sign-up/guest choice — six pages, one flow. Kept as a single
/// route because every page shares one job (get a first-time guest to
/// their first real screen with informed consent along the way) and none
/// of them is independently linkable; five routes would mean five entries
/// in the guard's vocabulary for a sequence nobody ever jumps into the
/// middle of.
///
/// Shown exactly once per install — [OnboardingController] persists that
/// — and never to a returning signed-in user; the router checks auth
/// state before this screen is ever reached.
class FirstRunFlowScreen extends ConsumerStatefulWidget {
  const FirstRunFlowScreen({super.key});

  @override
  ConsumerState<FirstRunFlowScreen> createState() => _FirstRunFlowScreenState();
}

enum _StepKind { intro, notificationPermission, locationPermission, choice }

class _FirstRunFlowScreenState extends ConsumerState<FirstRunFlowScreen> {
  late final PageController _pageController = PageController();
  int _page = 0;

  static final List<_StepKind> _steps = [
    for (final _ in onboardingSlides) _StepKind.intro,
    _StepKind.notificationPermission,
    _StepKind.locationPermission,
    _StepKind.choice,
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _goTo(int page) async {
    await _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _next() async {
    if (_page < _steps.length - 1) {
      await _goTo(_page + 1);
    }
  }

  /// Requests a real OS permission, but never lets a plugin failure (a
  /// platform channel that did not bind — the situation in a widget test,
  /// and occasionally a very old OEM ROM) stop the flow. Denial and
  /// failure are handled identically: the app has to work either way
  /// (§4's own graceful-degradation expectation for this feature), so
  /// there is nothing to branch on beyond "did we ask".
  Future<void> _requestPermission(Permission permission) async {
    try {
      await permission.request();
    } on Object {
      // Deliberately swallowed — see doc comment.
    }
    if (mounted) await _next();
  }

  Future<void> _finish(String destination) async {
    await ref.read(onboardingControllerProvider.notifier).markCompleted();
    if (!mounted) return;
    context.go(destination);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppGradients.vertical.colors.last,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(gradient: AppGradients.vertical),
          ),
          const GrainOverlay(opacity: 0.06),
          SafeArea(
            child: Column(
              children: [
                _TopRow(
                  page: _page,
                  pageCount: _steps.length,
                  onSkip: _steps[_page] == _StepKind.choice
                      ? null
                      : () => _goTo(_steps.length - 1),
                ),
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    physics: const NeverScrollableScrollPhysics(),
                    onPageChanged: (i) => setState(() => _page = i),
                    children: [
                      for (final slide in onboardingSlides)
                        _IntroPage(slide: slide),
                      _PermissionPage(
                        icon: AppIcons.notification,
                        title: 'Randevunu unutma',
                        body:
                            'Randevu hatırlatmaları, nöbetçi eczane '
                            'uyarıları ve yorumlarına gelen yanıtlar için '
                            'bildirim gönderelim.',
                        allowLabel: 'Bildirimlere izin ver',
                        onAllow: () =>
                            _requestPermission(Permission.notification),
                        onSkip: _next,
                      ),
                      _PermissionPage(
                        icon: AppIcons.location,
                        title: 'Sana en yakınını bul',
                        body:
                            'Konumunu kullanarak en yakın eczaneyi, '
                            'durağı ve işletmeleri göstermemize izin ver. '
                            'İstediğin zaman kapatabilirsin.',
                        allowLabel: 'Konuma izin ver',
                        onAllow: () => _requestPermission(Permission.location),
                        onSkip: _next,
                      ),
                      _ChoicePage(
                        onSignIn: () => _finish(
                          AppRoutes.signInPathReturningTo(AppRoutes.home),
                        ),
                        onSignUp: () => _finish(AppRoutes.signUp),
                        onGuest: () => _finish(AppRoutes.home),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      // Unused when the current page is the choice page (it has its own
      // three buttons), present everywhere else.
      bottomNavigationBar: _steps[_page] == _StepKind.choice
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(
                AppSpacing.space3,
                0,
                AppSpacing.space3,
                AppSpacing.space3,
              ),
              child: _PrimaryHeroButton(
                label: _steps[_page] == _StepKind.intro ? 'Devam et' : null,
                onPressed: _steps[_page] == _StepKind.intro ? _next : null,
              ),
            ),
    );
  }
}

class _TopRow extends StatelessWidget {
  const _TopRow({
    required this.page,
    required this.pageCount,
    required this.onSkip,
  });

  final int page;
  final int pageCount;
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space2,
        AppSpacing.space1,
        AppSpacing.space2,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                for (var i = 0; i < pageCount; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.half),
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      height: 3,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(
                          alpha: i <= page ? 0.95 : 0.28,
                        ),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (onSkip != null) ...[
            const SizedBox(width: AppSpacing.space2),
            TextButton(
              onPressed: onSkip,
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: const Text('Atla'),
            ),
          ] else
            const SizedBox(width: 64),
        ],
      ),
    );
  }
}

class _IntroPage extends StatelessWidget {
  const _IntroPage({required this.slide});

  final OnboardingSlide slide;

  @override
  Widget build(BuildContext context) {
    return _CenteredStep(
      badge: OnboardingBadge(icon: slide.icon),
      title: slide.title,
      body: slide.body,
    );
  }
}

class _PermissionPage extends StatelessWidget {
  const _PermissionPage({
    required this.icon,
    required this.title,
    required this.body,
    required this.allowLabel,
    required this.onAllow,
    required this.onSkip,
  });

  final IconData icon;
  final String title;
  final String body;
  final String allowLabel;
  final VoidCallback onAllow;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return _CenteredStep(
      badge: OnboardingBadge(icon: icon),
      title: title,
      body: body,
      trailing: Column(
        children: [
          const SizedBox(height: AppSpacing.space3),
          _PrimaryHeroButton(label: allowLabel, onPressed: onAllow),
          const SizedBox(height: AppSpacing.space1),
          TextButton(
            onPressed: onSkip,
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            child: const Text('Şimdi değil'),
          ),
        ],
      ),
    );
  }
}

class _ChoicePage extends StatelessWidget {
  const _ChoicePage({
    required this.onSignIn,
    required this.onSignUp,
    required this.onGuest,
  });

  final VoidCallback onSignIn;
  final VoidCallback onSignUp;
  final VoidCallback onGuest;

  @override
  Widget build(BuildContext context) {
    return _CenteredStep(
      badge: const OnboardingBadge(icon: AppIcons.guest),
      title: 'Başlayalım',
      body:
          'Hesap oluşturarak yorumlarını ve favorilerini sakla, ya da '
          'önce hesap açmadan şehri keşfetmeye başla.',
      trailing: Column(
        children: [
          const SizedBox(height: AppSpacing.space3),
          _PrimaryHeroButton(label: 'Hesap oluştur', onPressed: onSignUp),
          const SizedBox(height: AppSpacing.space1),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: onSignIn,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white),
                minimumSize: const Size(44, 52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.control),
                ),
              ),
              child: const Text('Zaten hesabım var'),
            ),
          ),
          const SizedBox(height: AppSpacing.space1),
          TextButton(
            onPressed: onGuest,
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            child: const Text('Misafir olarak devam et'),
          ),
        ],
      ),
    );
  }
}

/// Badge, title, body — the shape every page but the layout of its own
/// trailing controls shares.
class _CenteredStep extends StatelessWidget {
  const _CenteredStep({
    required this.badge,
    required this.title,
    required this.body,
    this.trailing,
  });

  final Widget badge;
  final String title;
  final String body;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space3),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: AppSpacing.space4),
            badge,
            const SizedBox(height: AppSpacing.space4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyles.headingLarge.copyWith(color: Colors.white),
            ),
            const SizedBox(height: AppSpacing.space1),
            Text(
              body,
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(
                color: Colors.white.withValues(alpha: 0.86),
                height: 1.5,
              ),
            ),
            ?trailing,
            const SizedBox(height: AppSpacing.space2),
          ],
        ),
      ),
    );
  }
}

/// A solid white button for use directly on the gradient background.
///
/// AppButton's own primary variant paints the signature gradient — correct
/// on a neutral surface, muddy on top of a screen that is already that
/// gradient. This is the hero-surface equivalent: white fill, brand-blue
/// label, the same press/glow language as AppButton without stacking a
/// second gradient on the first.
class _PrimaryHeroButton extends StatelessWidget {
  const _PrimaryHeroButton({required this.label, required this.onPressed});

  final String? label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    if (label == null) return const SizedBox(height: 52);
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: AppGradients.vertical.colors.last,
          elevation: 0,
          minimumSize: const Size(44, 52),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.control),
          ),
        ),
        child: Text(label!, textAlign: TextAlign.center),
      ),
    );
  }
}
