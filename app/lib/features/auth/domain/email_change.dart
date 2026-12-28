/// A verified primary address and any outstanding request. Avoid a record:
/// its generated toString would include both addresses in diagnostics.
final class EmailChange {
  const EmailChange({required this.current, this.pending});

  final String current;
  final String? pending;

  bool accepts(String email) =>
      pending != null && (email == current || email == pending);

  bool matches(EmailChange other) =>
      current == other.current && pending == other.pending;
}
