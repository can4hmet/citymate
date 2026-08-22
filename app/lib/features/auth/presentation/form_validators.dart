/// Field validators for the auth forms.
///
/// Free functions rather than methods on a form object: they carry no
/// state, they are shared between sign-in, sign-up and reset, and they are
/// worth testing on their own. Each returns null when the value is
/// acceptable and a Turkish sentence when it is not.
///
/// All of them are *convenience*, never authority. The server re-validates
/// everything (§1.7); these exist so a user learns about a typo before
/// waiting for a round trip.
library;

/// Deliberately permissive.
///
/// The full RFC 5322 grammar allows addresses almost no validator gets
/// right, and every rule beyond "one @ with something either side" mostly
/// rejects real people — new TLDs, plus-addressing, non-ASCII locals. The
/// only address that truly counts as valid is one the confirmation email
/// reaches, so this catches typos and stops there.
String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'E-posta adresinizi girin.';
  if (email.contains(' ')) return 'E-posta adresi boşluk içeremez.';

  final parts = email.split('@');
  if (parts.length != 2 || parts[0].isEmpty || parts[1].isEmpty) {
    return 'Geçerli bir e-posta adresi girin (örnek: ad@site.com).';
  }
  if (!parts[1].contains('.') ||
      parts[1].startsWith('.') ||
      parts[1].endsWith('.')) {
    return 'Geçerli bir e-posta adresi girin (örnek: ad@site.com).';
  }
  return null;
}

/// Turkish mobile numbers, however they were typed.
///
/// People write their number six different ways — `0555 111 22 33`,
/// `+90 555 111 22 33`, `5551112233`, with dashes, with brackets — and all
/// six are the same number. Everything that is not a digit is dropped, the
/// leading `0` or `90` is peeled off, and what has to be left is ten digits
/// starting with `5`.
///
/// Returns the number in E.164 (`+905551112233`), which is the only form
/// the SMS provider accepts, or null when it is not a valid mobile number.
/// **Never guesses**: a landline or a nine-digit typo comes back null
/// rather than being padded into something plausible.
String? normalisePhone(String? value) {
  final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return null;

  var local = digits;
  if (local.startsWith('90') && local.length > 10) {
    local = local.substring(2);
  }
  if (local.startsWith('0')) local = local.substring(1);

  // Turkish mobile numbers are ten digits and every operator's prefix
  // starts with 5. A landline (2xx, 3xx, 4xx) cannot receive an SMS, so
  // accepting one would send a code into a void.
  if (local.length != 10 || !local.startsWith('5')) return null;
  return '+90$local';
}

/// The message for a number [normalisePhone] rejected, or null when it is
/// fine.
String? validatePhone(String? value) {
  final raw = value?.trim() ?? '';
  if (raw.isEmpty) return 'Telefon numaranızı girin.';
  if (normalisePhone(raw) == null) {
    return 'Cep telefonu numaranızı girin (örnek: 0555 111 22 33).';
  }
  return null;
}

/// The name shown on reviews and to businesses when a booking is made, so
/// it has to be a name a person would recognise — but not so strict that
/// it argues with someone about their own name.
String? validateDisplayName(String? value) {
  final name = value?.trim() ?? '';
  if (name.isEmpty) return 'Adınızı girin.';
  if (name.length < 2) return 'Adınız en az 2 karakter olmalı.';
  if (name.length > 60) return 'Adınız en fazla 60 karakter olabilir.';
  return null;
}
