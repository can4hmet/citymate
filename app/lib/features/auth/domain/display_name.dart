// Matches the profile trigger. PostgreSQL char_length counts Unicode code
// points. Joiners and variation selectors may be part of a visible name.
final _forbidden = RegExp(
  r'[\u0000-\u001f\u007f-\u009f\u061c\u200e\u200f\u2028-\u202e\u2066-\u2069]',
);
final _content = RegExp(
  r'[^\s\p{Default_Ignorable_Code_Point}\u2800]',
  unicode: true,
);

String? validateDisplayName(String? value) {
  final name = value?.trim() ?? '';
  if (name.isEmpty) return 'Adınızı girin.';
  final length = name.runes.length;
  if (length < 2) return 'Adınız en az 2 karakter olmalı.';
  if (length > 60) return 'Adınız en fazla 60 karakter olabilir.';
  if (_forbidden.hasMatch(name) || !_content.hasMatch(name)) {
    return 'Geçerli bir ad girin.';
  }
  return null;
}
