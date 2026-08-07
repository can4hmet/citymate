import 'package:flutter/foundation.dart';

/// A legal document as the app holds it.
///
/// Documents are versioned and dated because §12 requires it: when a
/// document changes materially the user has to be told and, for the
/// mandatory ones, asked again. That is only possible if what they agreed
/// to was recorded with a version, which is why [version] is part of the
/// consent record and not just a footer.
@immutable
class LegalDocument {
  const LegalDocument({
    required this.id,
    required this.title,
    required this.version,
    required this.effectiveFrom,
    required this.sections,
  });

  /// Stable key. Stored in the consent ledger, so it must never change
  /// once a version has been agreed to by anyone.
  final String id;

  final String title;
  final String version;
  final DateTime effectiveFrom;
  final List<LegalSection> sections;
}

@immutable
class LegalSection {
  const LegalSection({required this.heading, required this.body});

  final String heading;

  /// Paragraphs. Kept as a list rather than one string with newlines so
  /// the renderer controls the spacing between them.
  final List<String> body;
}
