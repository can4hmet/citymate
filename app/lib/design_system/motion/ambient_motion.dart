/// The one switch that holds every never-ending ambient animation still.
///
/// Two of them exist: the core sliding inside the card's parked edge light,
/// and the bright point travelling around a control's ring. Both are
/// deliberately endless — they are what stops a lit edge reading as a lap of
/// light that ran once and burnt out — and an endless animation is exactly
/// what `pumpAndSettle` cannot settle, so any widget test touching an auth
/// screen would wait for one until it timed out.
///
/// This is the same escape hatch Flutter gives its own text cursor
/// (`EditableText.debugDeterministicCursor`) for the same reason. One flag
/// rather than one per widget, because a test that has to remember which
/// animations exist is a test that breaks the next time one is added.
///
/// Off in the product. Set once in a test file's `main`.
///
/// Note that this is *not* the accessibility setting: reduced motion is read
/// per widget from the MediaQuery, and stills these animations too.
abstract final class AmbientMotion {
  const AmbientMotion._();

  static bool debugStill = false;
}
