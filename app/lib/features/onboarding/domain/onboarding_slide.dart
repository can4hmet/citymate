import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:flutter/widgets.dart';

/// One of the three informational slides shown before the permission and
/// choice steps. Content, not chrome — CLAUDE.md §1.2 bans a "yakında"
/// placeholder, so each slide states a feature the product actually has
/// today, not a roadmap promise.
class OnboardingSlide {
  const OnboardingSlide({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;
}

final onboardingSlides = <OnboardingSlide>[
  const OnboardingSlide(
    icon: AppIcons.exploreCity,
    title: 'Şehrini keşfet',
    body:
        'Gittiğin şehri seç; işletmeleri, menüleri ve fiyatları gitmeden '
        'önce gör. CityMate tüm dünyayı değil, seçtiğin tek şehri gösterir.',
  ),
  const OnboardingSlide(
    icon: AppIcons.transitRoute,
    title: 'Nasıl gideceğini bil',
    body:
        'Metro, tramvay, otobüs ve dolmuş hatları aynı haritada. Bir '
        'işletmeye en yakın durağı ve hangi hatla gidebileceğini görürsün.',
  ),
  const OnboardingSlide(
    icon: AppIcons.offlineMode,
    title: 'İnternetsiz de yanında',
    body:
        'Şehrini indir, bağlantın olmasa bile haritayı, menüleri ve '
        'favorilerini kullanmaya devam et. (Premium)',
  ),
];
