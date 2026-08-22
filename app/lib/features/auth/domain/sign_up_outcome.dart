/// What happened when an account was created.
///
/// **The server decides this, not a flag in the app.** Whether a new
/// address has to be confirmed before it can be used is a project setting
/// (Supabase: Authentication → Providers → Email → *Confirm email*), and
/// it is the kind of setting that gets changed — off while a product is
/// being built and there is no custom mail sender yet, on before real
/// users arrive.
///
/// An app that hard-codes one answer is wrong half the time: with
/// confirmation off it strands a signed-in user on a code screen that
/// will never receive a code, and with it on it drops an unconfirmed user
/// into the app. So sign-up reports which of the two happened and the
/// screen follows, which means the verification flow stays fully wired and
/// tested while it is switched off, and comes back on its own the day the
/// setting changes.
enum SignUpOutcome {
  /// A session came back with the account: nothing to verify, the user is
  /// already signed in.
  signedIn,

  /// No session yet. A six-digit code is on its way to the address and
  /// the account is unusable until it is typed in.
  verificationRequired,
}
