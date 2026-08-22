/// One of the three informational slides shown before the theme,
/// permission and choice steps.
///
/// The copy answers "what is this app" and nothing smaller. An earlier
/// version led with menus, prices and opening hours; those are details of
/// one feature, and putting them first described a restaurant app. What
/// CityMate is, is a guide to one city — its places and how you move
/// between them — so that is what these three say, in that order.
///
/// One short sentence each. The city drawing beside them already shows
/// what the feature is, and a paragraph restating it in words is the kind
/// of onboarding copy people swipe past without reading.
class OnboardingSlide {
  const OnboardingSlide({required this.title, required this.body});

  final String title;
  final String body;
}

const onboardingSlides = <OnboardingSlide>[
  OnboardingSlide(
    title: 'Tek şehir,\ntek harita',
    body:
        'Bir şehir seçin. İşletmeler, ulaşım ve o anda açık olanlar tek bir '
        'haritada toplanır.',
  ),
  OnboardingSlide(
    title: 'Nasıl gideceğinizi\nbilin',
    // Not "metro, tramvay, otobüs ve dolmuş": §5 shows only the modes a
    // city actually runs, and most of them have no metro and no ferry.
    // Naming four here would promise all four to everyone.
    body:
        'Şehrinizde çalışan hatların tamamı sokakların üzerinde. Nereye, '
        'neyle gideceğinizi önceden görün.',
  ),
  OnboardingSlide(
    title: 'İnternetsiz de\nyanınızda',
    body:
        'Şehri indirin; bağlantı yokken de harita, işletmeler ve '
        'ulaşım elinizin altında kalsın.',
  ),
  // **Says what it does, not how it is wired.** An earlier draft explained
  // that the assistant only answers from this app's own data — true, and
  // an implementation detail nobody asked about on their first day. The
  // scope limit is a product rule (§8) enforced in code; the slide's job
  // is to make someone want to ask it something.
  OnboardingSlide(
    title: 'Sorun,\nPusula bulsun',
    body:
        'Nerede kahvaltı edilir, oraya hangi hatla gidilir, bu gece hangi '
        'eczane açık — sorun, sizi doğrudan götürsün.',
  ),
];
