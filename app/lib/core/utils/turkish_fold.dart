/// Turkish-aware folding, for matching what someone typed against a name.
///
/// Two problems stacked on top of each other, and Dart's `toLowerCase`
/// solves neither.
///
/// **The dotted and dotless i.** Turkish has four i's, not two: I/ı and
/// İ/i. Unicode's default casing is written for languages with two, so
/// `'İ'.toLowerCase()` returns an `i` followed by a *combining dot above* —
/// two code units that look like an i and equal nothing anyone can type.
/// `'I'.toLowerCase()` returns `i` where Turkish wants `ı`. Left alone,
/// "istanbul" never finds İstanbul and "isparta" never finds Isparta.
///
/// **The keyboard.** Even with correct casing, ç ğ ı ö ş ü are letters most
/// people will not reach for while typing a search box one-handed. Someone
/// looking for Şırnak types "sirnak", and a search that answers "no results"
/// to that is broken regardless of how correct its casing is.
///
/// So both sides of a comparison are folded to plain ASCII lowercase. This
/// is *only* for matching — never for display, where the name is always
/// shown as it is spelled.
library;

/// Every letter that needs a hand, mapped to what it folds to.
///
/// The uppercase forms are listed explicitly rather than lowercased first,
/// because lowercasing is the step that goes wrong: this table has to be
/// applied *before* `toLowerCase` ever sees İ or I.
const Map<String, String> _folded = {
  'İ': 'i', 'I': 'i', 'ı': 'i',
  'Ş': 's', 'ş': 's',
  'Ğ': 'g', 'ğ': 'g',
  'Ü': 'u', 'ü': 'u',
  'Ö': 'o', 'ö': 'o',
  'Ç': 'c', 'ç': 'c',
  // Not in any province name, but in enough place and business names that
  // leaving them out would be an arbitrary line.
  'Â': 'a', 'â': 'a',
  'Î': 'i', 'î': 'i',
  'Û': 'u', 'û': 'u',
};

/// Folds [input] to the form comparisons are made in.
///
/// Lowercase ASCII, diacritics removed, outer whitespace trimmed and inner
/// runs collapsed to one space — so "  Afyon   karahisar " and
/// "Afyon karahisar" are the same query.
String foldTurkish(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    final character = String.fromCharCode(rune);
    buffer.write(_folded[character] ?? character.toLowerCase());
  }
  return buffer.toString().trim().replaceAll(RegExp(r'\s+'), ' ');
}

/// Whether [name] matches what someone typed in [query].
///
/// A substring match on the folded forms. Anchoring to the start of the
/// name was the first version and it was wrong for this list: "maraş"
/// should find Kahramanmaraş, and "hisar" should find Afyonkarahisar —
/// people search for the part of a long name they remember, not its first
/// syllable.
///
/// An empty or whitespace-only query matches everything, which is what
/// keeps the full list on screen before anyone types.
bool turkishContains(String name, String query) {
  final needle = foldTurkish(query);
  if (needle.isEmpty) return true;
  return foldTurkish(name).contains(needle);
}

/// Whether [name] begins with what someone typed in [query].
///
/// The picker matches on prefixes, not on substrings, and the difference is
/// the difference between a useful list and a random one: pressing "m"
/// should offer Malatya, Manisa, Mardin, Mersin, Muğla and Muş — not
/// Kahramanmaraş, Osmaniye and Çanakkale as well, which is what a substring
/// match returns and what someone reaching for their own city has to read
/// past.
///
/// An empty or whitespace-only query matches everything.
bool turkishStartsWith(String name, String query) {
  final needle = foldTurkish(query);
  if (needle.isEmpty) return true;
  return foldTurkish(name).startsWith(needle);
}

/// The Turkish alphabet, in its own order.
///
/// Six of these letters do not exist in ASCII and every one of them sits
/// *above* it in Unicode, so a default sort collects Çanakkale, Iğdır,
/// Şırnak and Üsküdar into a clump below Zonguldak. In a list whose whole
/// job is to be scanned rather than searched, that is not a cosmetic fault.
///
/// Note ı before i: the dotless letter comes first, which is the opposite
/// of what code-unit order gives.
const String _alphabet = 'abcçdefgğhıijklmnoöprsştuüvyz';

/// Rank of each letter, built once. Anything absent — a space, a hyphen,
/// a digit — sorts before every letter, which puts "Afyon karahisar" ahead
/// of "Afyonkarahisar" the way a reader expects.
final Map<int, int> _collation = {
  for (var index = 0; index < _alphabet.length; index++)
    _alphabet.codeUnitAt(index): index + 32,
};

int _rank(int codeUnit) => _collation[codeUnit] ?? 0;

/// Compares two names the way a Turkish reader would sort them.
///
/// Case-insensitive, and folding-aware only as far as casing: the letters
/// keep their own places, so ç sorts between c and d rather than collapsing
/// onto c. That is the difference between collation and the folding above,
/// and it is deliberate that they disagree — matching wants ç and c to be
/// the same letter, ordering wants them next to each other but distinct.
int compareTurkish(String a, String b) {
  final left = _lowerTurkish(a);
  final right = _lowerTurkish(b);
  final shared = left.length < right.length ? left.length : right.length;
  for (var index = 0; index < shared; index++) {
    final difference =
        _rank(left.codeUnitAt(index)) - _rank(right.codeUnitAt(index));
    if (difference != 0) return difference;
  }
  return left.length - right.length;
}

/// Lowercase by Turkish rules, keeping the letters themselves.
///
/// [foldTurkish] cannot be reused here: it flattens ç to c, which is
/// exactly what an ordering must not do.
String _lowerTurkish(String input) {
  const lowered = {'İ': 'i', 'I': 'ı'};
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    final character = String.fromCharCode(rune);
    buffer.write(lowered[character] ?? character.toLowerCase());
  }
  return buffer.toString();
}
