import 'package:flutter_test/flutter_test.dart';
import 'package:forgebase/utils/search_text.dart';

void main() {
  group('normalizeSearch', () {
    test('lowercases and strips accents', () {
      expect(normalizeSearch('Mário NOGUEIRA'), 'mario nogueira');
      expect(normalizeSearch('Ñandú Ção Über'), 'nandu cao uber');
    });

    test('collapses spaces and trims', () {
      expect(normalizeSearch('  Maria   Clara \t Reis  '), 'maria clara reis');
    });

    test('empty stays empty', () {
      expect(normalizeSearch('   '), '');
    });
  });

  group('searchPrefixes', () {
    test('contains prefixes of the full name and of each word', () {
      final prefixes = searchPrefixes('Mário Nogueira');
      expect(
        prefixes,
        containsAll(['m', 'ma', 'mario', 'mario n', 'n', 'nog']),
      );
      expect(prefixes, isNot(contains('á')));
    });

    test('has no duplicates', () {
      final prefixes = searchPrefixes('ana ana');
      expect(prefixes.toSet().length, prefixes.length);
    });

    test('is limited to 20 characters per token', () {
      final prefixes = searchPrefixes('a' * 40);
      expect(prefixes.every((p) => p.length <= 20), isTrue);
      expect(prefixes.length, 20);
    });

    test('is capped at 200 entries', () {
      final name = List.generate(
        60,
        (i) => '${String.fromCharCode(97 + i % 26)}${'x' * (i % 15 + 5)}$i',
      ).join(' ');
      expect(searchPrefixes(name).length, lessThanOrEqualTo(200));
    });

    test('empty name has no prefixes', () {
      expect(searchPrefixes('  '), isEmpty);
    });
  });

  group('matchesSearch', () {
    test('matches the start of the name or of any word', () {
      expect(matchesSearch('Mário Nogueira', 'mar'), isTrue);
      expect(matchesSearch('Mário Nogueira', 'NOG'), isTrue);
      expect(matchesSearch('Mário Nogueira', 'mario n'), isTrue);
    });

    test('does not match the middle of a word', () {
      expect(matchesSearch('Mário Nogueira', 'ueira'), isFalse);
    });

    test('checks the full term even above 20 characters', () {
      expect(matchesSearch('a' * 25, 'a' * 22), isTrue);
      expect(matchesSearch('${'a' * 20}b', '${'a' * 20}c'), isFalse);
    });
  });

  test('truncateRunes', () {
    expect(truncateRunes('abcdef', 3), 'abc');
    expect(truncateRunes('ab', 3), 'ab');
  });
}
