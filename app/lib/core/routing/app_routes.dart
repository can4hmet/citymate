/// Route path constants.
///
/// Plain strings rather than go_router_builder codegen: there are still few
/// enough routes that the generated types would cost more than they save.
/// Revisit once the map, business and settings trees land.
abstract final class AppRoutes {
  const AppRoutes._();

  /// Shown only while the stored session is being read. Never linked to.
  static const String splash = '/splash';

  /// Intro slides → permission priming → sign-in/sign-up/guest choice.
  /// Shown once per install, to guests only — see `resolveAuthRedirect`.
  static const String onboarding = '/hosgeldin';

  static const String home = '/';
  static const String showcaseDetail = '/showcase/:category';

  /// Pick the city the app is going to be about. Where `/` sends anyone who
  /// has not chosen one yet.
  static const String citySelect = '/sehir-sec';

  /// One city's map. The slug is a province slug — `mersin`, `adana` —
  /// which makes the address readable and shareable, and means a deep link
  /// carries the whole state this screen needs.
  static const String city = '/sehir/:il';

  static String cityPath(String slug) => '/sehir/$slug';

  /// The path parameter [city] is keyed by.
  static const String citySlugParam = 'il';

  static const String signIn = '/giris';
  static const String signUp = '/kayit';
  static const String registration = '/belge-onayi';
  static const String forgotPassword = '/sifremi-unuttum';

  /// Phone entry. One screen for both signing in and signing up: with no
  /// password to set there is nothing to tell the two apart, and the code
  /// screen after it is the same either way.
  static const String phoneSignIn = '/telefon';

  /// Six-digit code entry, for whichever channel sent it.
  static const String verifyCode = '/dogrula';

  /// The end of the reset flow.
  ///
  /// **Guarded, not an auth screen.** Verifying a reset code produces a
  /// session, so whoever reaches this is signed in — and the guard sends
  /// signed-in users *away* from auth screens, which would have bounced
  /// them into the app before they had set a password. Listing it as
  /// guarded says the true thing instead: it needs an account, and a guest
  /// who types the URL is sent to sign-in.
  static const String newPassword = '/sifre-yenile';

  /// The settings tree, with the account at the top of it (§4).
  ///
  /// **One page, not two.** It used to be `/hesabim`, and the settings §4
  /// describes were nowhere: two destinations called "account" and
  /// "settings" are the same thing under two names, and nobody can guess
  /// which of them holds the theme switch.
  ///
  /// **Open to guests.** It used to be guarded, and that made the one
  /// button on the map a trapdoor: a visitor who tapped it to change the
  /// theme, read the privacy policy or check what the app collects was
  /// asked to sign in first. Most of this tree is about the device, not the
  /// account — appearance, location, storage, language, accessibility, the
  /// legal documents — and none of it needs to know who you are. The rows
  /// that genuinely do are guarded individually and send you to sign-in
  /// with a way back, which is the difference between a door and a wall.
  static const String settings = '/ayarlar';

  static const String legalDocument = '/hukuki/:documentId';

  /// Dev-only component gallery. Registered in the router only under
  /// `kDebugMode` — absent, unlinked and unreachable in a release build.
  /// CLAUDE.md is explicit that this screen must never be something a
  /// real user can open.
  static const String debugShowcase = '/_debug/tasarim-sistemi';

  static String showcaseDetailPath(String category) => '/showcase/$category';

  static String legalDocumentPath(String documentId) => '/hukuki/$documentId';

  /// Where the code went — an address or an E.164 number — carried so the
  /// verify screen can name it and offer to resend to it. Display and
  /// resend input only; never a claim about who the user is.
  static const String destinationParam = 'hedef';

  /// Which channel sent the code, so one screen can serve both.
  static const String channelParam = 'kanal';

  /// Why the code was sent — activating an account or resetting a
  /// password. The screen looks the same; the endpoint behind it does not.
  static const String purposeParam = 'amac';

  static String verifyCodePath({
    required String channel,
    required String destination,
    String? purpose,
    String? returnTo,
  }) => authPath(
    verifyCode,
    returnTo: returnTo,
    parameters: {
      channelParam: channel,
      destinationParam: destination,
      purposeParam: ?purpose,
    },
  );

  /// The query parameter carrying "where the user was heading" through the
  /// sign-in detour. Named once here so the guard and the screens cannot
  /// drift apart on the spelling.
  static const String returnToParam = 'from';

  /// Keep the entire destination (including its own query and fragment)
  /// as one value. It is validated by safeReturnTarget before navigation.
  static String authPath(
    String path, {
    required String? returnTo,
    Map<String, String> parameters = const {},
  }) {
    final query = {
      ...parameters,
      if (returnTo != null && returnTo.isNotEmpty) returnToParam: returnTo,
    };
    return query.isEmpty
        ? path
        : Uri(path: path, queryParameters: query).toString();
  }

  static String signInPathReturningTo(String? location) =>
      authPath(signIn, returnTo: location);

  /// Screens a guest may not open. Everything not listed is public, which
  /// is the right default for this product: §1.11 says a visitor explores
  /// freely and is only stopped at the moment they try to review, book or
  /// favourite something.
  static const Set<String> guarded = {newPassword};
}
