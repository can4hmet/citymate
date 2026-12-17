import 'package:flutter/foundation.dart';

/// Only the mandatory group. Marketing is a separate decision in Settings.
@immutable
class ConsentDecisions {
  const ConsentDecisions({
    required this.documentVersion,
    required this.accepted,
  });

  final String documentVersion;
  final bool accepted;
}

/// Never serialized into a deep link. A code entered without the original
/// form still signs in, but must go through the registration consent screen.
typedef VerificationConsent = ({String destination, ConsentDecisions decision});

enum RegistrationStatus {
  checking,
  required,
  saving,
  saveFailed,
  accepted,
  outdated,
  failed,
}
