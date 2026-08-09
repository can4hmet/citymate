import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/backdrop/mesh_field.dart';
import 'package:citymate/design_system/components/buttons/app_button.dart';
import 'package:citymate/design_system/components/surfaces/glass_surface.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/onboarding/application/onboarding_controller.dart';
import 'package:citymate/features/onboarding/domain/onboarding_slide.dart';
import 'package:citymate/features/onboarding/presentation/widgets/bento_showcase.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

/// The whole first-run experience, as one screen with an internal
/// [PageView].
///
/// Three informational slides, two permission-priming pages, then the
/// sign-in/sign-up/guest choice — six pages, one flow. Kept as a single
/// route because every page shares one job (get a first-time guest to
/// their first real screen with informed consent along the way) and none
/// of them is independently linkable.
///
/// Layout follows the same composition as the auth screens: a full-bleed
/// [MeshField] behind everything, content set against the left margin
/// under an eyebrow label, and glass panels floating over the field. The
/// intro slides carry a [BentoShowcase] rather than a centred icon —
/// the earlier version's three identical badges made three slides look
/// like the same slide shown three times.
///
/// Shown exactly once per install ([OnboardingController] persists that),
/// and never to a returning signed-in user; the router checks auth state
/// before this screen is reached.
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

  static const List<BentoShowcaseKind> _showcases = [
    BentoShowcaseKind.discover,
    BentoShowcaseKind.transit,
    BentoShowcaseKind.offline,
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _goTo(int page) async {
    await _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _next() async {
    if (_page < _steps.length - 1) await _goTo(_page + 1);
  }

  /// Requests a real OS permission, but never lets a plugin failure (a
  /// platform channel that did not bind — the situation in a widget test,
  /// and occasionally a very old OEM ROM) stop the flow. Denial and
  /// failure are handled identically: the app has to work either way, so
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
    final onChoice = _steps[_page] == _StepKind.choice;

    return Scaffold(
      backgroundColor: context.colors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const MeshField(),
          SafeArea(
            child: Column(
              children: [
                _ProgressRail(
                  page: _page,
                  pageCount: _steps.length,
                  onSkip: onChoice ? null : () => _goTo(_steps.length - 1),
                ),
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    physics: const NeverScrollableScrollPhysics(),
                    onPageChanged: (i) => setState(() => _page = i),
                    children: [
                      for (var i = 0; i < onboardingSlides.length; i++)
                        _IntroPage(
                          slide: onboardingSlides[i],
                          showcase: _showcases[i],
                          index: i,
                        ),
                      _PermissionPage(
                        icon: AppIcons.notification,
                        eyebrow: 'BİLDİRİMLER',
                        title: 'Randevunu unutma',
                        body:
                            'Randevu hatırlatmaları, nöbetçi eczane uyarıları '
                            've yorumlarına gelen yanıtlar için bildirim '
                            'gönderelim.',
                        reasons: const [
                          'Randevundan önce hatırlatma',
                          'Gece nöbetçi eczane uyarısı',
                          'Yorumuna gelen yanıt',
                        ],
                        allowLabel: 'Bildirimlere izin ver',
                        onAllow: () =>
                            _requestPermission(Permission.notification),
                        onSkip: _next,
                      ),
                      _PermissionPage(
                        icon: AppIcons.location,
                        eyebrow: 'KONUM',
                        title: 'Sana en yakınını bul',
                        body:
                            'Konumunla en yakın eczaneyi, durağı ve '
                            'işletmeleri gösterebiliriz. İstediğin zaman '
                            'kapatabilirsin.',
                        reasons: const [
                          'Yakınındaki açık işletmeler',
                          'Sana en yakın durak',
                          'Konum geçmişin sunucuda tutulmaz',
                        ],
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
                if (!onChoice)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.space3,
                      0,
                      AppSpacing.space3,
                      AppSpacing.space3,
                    ),
                    child: _steps[_page] == _StepKind.intro
                        ? AppButton(label: 'Devam et', onPressed: _next)
                        : const SizedBox(height: 52),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Segment bars plus the skip control.
class _ProgressRail extends StatelessWidget {
  const _ProgressRail({
    required this.page,
    required this.pageCount,
    required this.onSkip,
  });

  final int page;
  final int pageCount;
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space3,
        AppSpacing.space2,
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
                      duration: const Duration(milliseconds: 240),
                      height: 3,
                      decoration: BoxDecoration(
                        color: i <= page ? colors.brand : colors.hairline,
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
            TextButton(onPressed: onSkip, child: const Text('Atla')),
          ] else
            const SizedBox(width: 64),
        ],
      ),
    );
  }
}

/// Eyebrow + big title + one sentence, then the bento showcase.
class _IntroPage extends StatelessWidget {
  const _IntroPage({
    required this.slide,
    required this.showcase,
    required this.index,
  });

  final OnboardingSlide slide;
  final BentoShowcaseKind showcase;
  final int index;

  @override
  Widget build(BuildContext context) {
    return _StepBody(
      eyebrow: '0${index + 1} / 03',
      title: slide.title,
      body: slide.body,
      children: [BentoShowcase(kind: showcase)],
    );
  }
}

/// Permission priming: says what the permission buys before the OS dialog
/// appears, and lists the specific things it is used for.
class _PermissionPage extends StatelessWidget {
  const _PermissionPage({
    required this.icon,
    required this.eyebrow,
    required this.title,
    required this.body,
    required this.reasons,
    required this.allowLabel,
    required this.onAllow,
    required this.onSkip,
  });

  final IconData icon;
  final String eyebrow;
  final String title;
  final String body;
  final List<String> reasons;
  final String allowLabel;
  final VoidCallback onAllow;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return _StepBody(
      eyebrow: eyebrow,
      title: title,
      body: body,
      children: [
        GlassSurface(
          borderRadius: AppRadii.card,
          tintOpacity: 0.30,
          padding: const EdgeInsets.all(AppSpacing.space2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final reason in reasons)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.space1),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(AppIcons.fieldValid, size: 16, color: colors.brand),
                      const SizedBox(width: AppSpacing.space1),
                      Expanded(
                        child: Text(
                          reason,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.space3),
        AppButton(label: allowLabel, leadingIcon: icon, onPressed: onAllow),
        const SizedBox(height: AppSpacing.half),
        AppButton(
          label: 'Şimdi değil',
          variant: AppButtonVariant.text,
          onPressed: onSkip,
        ),
      ],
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
    return _StepBody(
      eyebrow: 'HAZIRSIN',
      title: 'Başlayalım',
      body:
          'Hesap açarsan yorumların ve favorilerin seninle kalır. '
          'Sadece keşfetmek istiyorsan hesap gerekmiyor.',
      children: [
        AppButton(label: 'Hesap oluştur', onPressed: onSignUp),
        const SizedBox(height: AppSpacing.space1),
        AppButton(
          label: 'Zaten hesabım var',
          variant: AppButtonVariant.secondary,
          onPressed: onSignIn,
        ),
        const SizedBox(height: AppSpacing.half),
        AppButton(
          label: 'Misafir olarak devam et',
          variant: AppButtonVariant.text,
          leadingIcon: AppIcons.guest,
          onPressed: onGuest,
        ),
      ],
    );
  }
}

/// The shared shape of every page: left-aligned eyebrow, oversized title,
/// one supporting sentence, then whatever that page carries.
class _StepBody extends StatelessWidget {
  const _StepBody({
    required this.eyebrow,
    required this.title,
    required this.body,
    required this.children,
  });

  final String eyebrow;
  final String title;
  final String body;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    // SliverFillRemaining rather than a plain scroll view: the content on
    // these pages is short, and pinned to the top it left roughly 40% of
    // the screen empty between the last tile and the button — which reads
    // as an unfinished screen, not a sparse one. This centres it when it
    // fits and scrolls normally when it does not.
    return CustomScrollView(
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.space3,
              AppSpacing.space2,
              AppSpacing.space3,
              AppSpacing.space2,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      eyebrow,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: colors.textTertiary,
                        letterSpacing: 2.4,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.space1),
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
                      body,
                      style: AppTextStyles.body.copyWith(
                        color: colors.textSecondary,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.space3),
                    ...children,
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
