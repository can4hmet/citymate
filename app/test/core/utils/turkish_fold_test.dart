import 'package:citymate/core/utils/turkish_fold.dart';
import 'package:flutter_test/flutter_test.dart';

/// Search has to work for someone typing on a phone keyboard in a hurry,
/// which means it cannot require the dotted İ, the ı, or any of the four
/// other letters Turkish has and an ASCII keyboard does not. These lock in
/// the two halves of that: the Turkish casing rules Dart's own
/// `toLowerCase` gets wrong, and the fold to ASCII on top.
void main() {
  group('foldTurkish', () {
    test('lowercases the dotted capital I to a dotted i, then folds it', () {
      // Dart's toLowerCase maps İ (U+0130) to "i̇" — an i with a combining
      // dot above, two code units. Left alone that never equals the "i"
      // anyone types, so "istanbul" would not find İstanbul.
      expect(foldTurkish('İstanbul'), 'istanbul');
      expect(foldTurkish('İSTANBUL'), 'istanbul');
    });

    test('lowercases the dotless capital I to a dotless i, then folds it', () {
      // The other half of the same rule: in Turkish I lowercases to ı, not
      // to i. Both end up as "i" after the fold, which is what a keyboard
      // without ı needs.
      expect(foldTurkish('Isparta'), 'isparta');
      expect(foldTurkish('Iğdır'), 'igdir');
    });

    test('folds every letter Turkish has and an ASCII keyboard does not', () {
      expect(foldTurkish('ÇĞİÖŞÜ'), 'cgiosu');
      expect(foldTurkish('çğıöşü'), 'cgiosu');
    });

    test('leaves letters it has no business touching alone', () {
      expect(foldTurkish('Mersin'), 'mersin');
      expect(foldTurkish('Zonguldak'), 'zonguldak');
    });

    test('folds the names that actually collide in the province list', () {
      // Şırnak and Sırnak, Iğdır and Igdir, Şanlıurfa and Sanliurfa: the
      // three anyone types wrong first.
      expect(foldTurkish('Şırnak'), foldTurkish('Sirnak'));
      expect(foldTurkish('Iğdır'), foldTurkish('Igdir'));
      expect(foldTurkish('Şanlıurfa'), foldTurkish('Sanliurfa'));
      expect(foldTurkish('Kahramanmaraş'), foldTurkish('kahramanmaras'));
    });

    test('does not collapse names that are genuinely different', () {
      expect(foldTurkish('Adana'), isNot(foldTurkish('Adıyaman')));
      expect(foldTurkish('Aydın'), isNot(foldTurkish('Ardahan')));
    });

    test('trims and collapses whitespace so a stray space still matches', () {
      expect(foldTurkish('  Afyon   karahisar '), 'afyon karahisar');
    });

    test('survives an empty string and one made only of spaces', () {
      expect(foldTurkish(''), '');
      expect(foldTurkish('   '), '');
    });
  });

  group('turkishContains', () {
    test('matches the part of a long name someone actually remembers', () {
      expect(turkishContains('Afyonkarahisar', 'afyon'), isTrue);
      expect(turkishContains('Kahramanmaraş', 'maras'), isTrue);
    });

    test('matches without the diacritics', () {
      expect(turkishContains('Şırnak', 'sir'), isTrue);
      expect(turkishContains('İstanbul', 'ist'), isTrue);
    });

    test('an empty query matches everything, so the list stays whole', () {
      expect(turkishContains('Mersin', ''), isTrue);
      expect(turkishContains('Mersin', '   '), isTrue);
    });

    test('does not match a name that has nothing to do with the query', () {
      expect(turkishContains('Mersin', 'ankara'), isFalse);
    });
  });

  group('compareTurkish', () {
    /// Dart's default compare is by code unit, and every Turkish letter
    /// sits above ASCII — so an A-to-Z list of provinces put Çanakkale,
    /// Iğdır, Şırnak and Ünye in a clump at the very bottom, after Zonguldak.
    /// A list in the wrong order is not a small thing here: it is the only
    /// way to find a province without typing.
    test('puts ç after c and before d, where the alphabet has it', () {
      final names = ['Denizli', 'Çanakkale', 'Corum']..sort(compareTurkish);
      expect(names, ['Corum', 'Çanakkale', 'Denizli']);
    });

    test('puts ı before i, which is the other way round from Unicode', () {
      final names = ['İzmir', 'Isparta', 'İstanbul']..sort(compareTurkish);
      expect(names, ['Isparta', 'İstanbul', 'İzmir']);
    });

    test('puts ş after s, so Şırnak is not exiled past Zonguldak', () {
      final names = ['Zonguldak', 'Şırnak', 'Sinop']..sort(compareTurkish);
      expect(names, ['Sinop', 'Şırnak', 'Zonguldak']);
    });

    test('puts ğ after g, ö after o and ü after u', () {
      expect(compareTurkish('Ağrı', 'Ahlat'), isNegative);
      expect(compareTurkish('Ordu', 'Ödemiş'), isNegative);
      expect(compareTurkish('Uşak', 'Ünye'), isNegative);
    });

    test('orders a shared prefix by length, not by chance', () {
      expect(compareTurkish('Ada', 'Adana'), isNegative);
      expect(compareTurkish('Adana', 'Adana'), isZero);
    });

    test('ignores case, because a list is not a place to shout', () {
      expect(compareTurkish('mersin', 'Mersin'), isZero);
      expect(compareTurkish('ANKARA', 'ankara'), isZero);
    });
  });
}
