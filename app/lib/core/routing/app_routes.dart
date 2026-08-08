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

  static const String signIn = '/giris';
  static const String signUp = '/kayit';
  static const String forgotPassword = '/sifremi-unuttum';
  static const String verifyEmail = '/eposta-dogrula';

  /// Requires an account. Guests reaching it are sent to [signIn] and
  /// returned here afterwards.
  static const String account = '/hesabim';

  static const String legalDocument = '/hukuki/:documentId';

  /// Dev-only component gallery. Registered in the router only under
  /// `kDebugMode` — absent, unlinked and unreachable in a release build.
  /// CLAUDE.md is explicit that this screen must never be something a
  /// real user can open.
  static const String debugShowcase = '/_debug/tasarim-sistemi';

  static String showcaseDetailPath(String category) => '/showcase/$category';

  static String legalDocumentPath(String documentId) => '/hukuki/$documentId';

  /// The address is carried as a query parameter so the verify screen can
  /// say which inbox to check and can offer to resend to it. It is display
  /// and resend input only — never a claim about who the user is.
  static const String emailParam = 'eposta';

  static String verifyEmailPathFor(String email) =>
      '$verifyEmail?$emailParam=${Uri.encodeQueryComponent(email)}';

  /// The query parameter carrying "where the user was heading" through the
  /// sign-in detour. Named once here so the guard and the screens cannot
  /// drift apart on the spelling.
  static const String returnToParam = 'from';

  static String signInPathReturningTo(String location) =>
      '$signIn?$returnToParam=${Uri.encodeQueryComponent(location)}';

  /// Screens a guest may not open. Everything not listed is public, which
  /// is the right default for this product: §1.11 says a visitor explores
  /// freely and is only stopped at the moment they try to review, book or
  /// favourite something.
  static const Set<String> guarded = {account};
}
