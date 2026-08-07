import 'package:flutter/foundation.dart';

/// What a person agreed to at sign-up, and against which version of the
/// documents.
///
/// A value object rather than two loose booleans on the sign-up call,
/// because §12 treats the *version* as part of the consent: "I accepted
/// the terms" is not a durable fact once the terms change. Recording the
/// version is what makes it possible to know later who still needs to be
/// asked again.
///
/// The mandatory group is not modelled as a settable field. Sign-up cannot
/// complete without it, so a `false` here would be a state that the rest of
/// the system has no meaning for.
@immutable
class ConsentDecisions {
  const ConsentDecisions({
    required this.documentVersion,
    required this.marketing,
  });

  /// The version of the Terms / Privacy / KVKK texts that were on screen.
  final String documentVersion;

  /// Optional, freely given, refusable with no effect on anything else.
  final bool marketing;

  /// Sent as sign-up metadata and read by the database trigger, which is
  /// what actually writes the ledger — there is no session at sign-up
  /// time, so the client cannot insert the rows itself.
  Map<String, dynamic> toMetadata() => {
    'consent_document_version': documentVersion,
    'consent_marketing': marketing,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConsentDecisions &&
          other.documentVersion == documentVersion &&
          other.marketing == marketing;

  @override
  int get hashCode => Object.hash(documentVersion, marketing);

  @override
  String toString() =>
      'ConsentDecisions(version: $documentVersion, marketing: $marketing)';
}
