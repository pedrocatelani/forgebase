import 'package:flutter_test/flutter_test.dart';
import 'package:forgebase/utils/badges.dart';

List<Map<String, dynamic>> _decks(List<num> sas) => [
  for (final value in sas) {'sas': value},
];

void main() {
  group('tiers by deck count', () {
    final cases = {
      0: BadgeTier.chained,
      9: BadgeTier.chained,
      10: BadgeTier.unforged,
      49: BadgeTier.unforged,
      50: BadgeTier.aember,
      149: BadgeTier.aember,
      150: BadgeTier.darkAember,
      400: BadgeTier.darkAember,
    };
    cases.forEach((count, tier) {
      test('$count decks is ${tier.name}', () {
        final stats = BadgeStats(deckCount: count, sasTop5: 0);
        expect(stats.tier(ForgeBadge.decks), tier);
      });
    });
  });

  group('tiers by top 5 SAS', () {
    final cases = {
      0: BadgeTier.chained,
      324: BadgeTier.chained,
      325: BadgeTier.unforged,
      374: BadgeTier.unforged,
      375: BadgeTier.aember,
      424: BadgeTier.aember,
      425: BadgeTier.darkAember,
    };
    cases.forEach((sum, tier) {
      test('$sum is ${tier.name}', () {
        final stats = BadgeStats(deckCount: 5, sasTop5: sum);
        expect(stats.tier(ForgeBadge.sas), tier);
      });
    });
  });

  group('BadgeStats.fromDecks', () {
    test('sums the decks that exist when there are fewer than 5', () {
      final stats = BadgeStats.fromDecks(_decks([80, 70]));
      expect(stats.deckCount, 2);
      expect(stats.sasTop5, 150);
    });

    test('keeps only the 5 highest when there are more than 5', () {
      final stats = BadgeStats.fromDecks(_decks([10, 90, 80, 70, 60, 50, 5]));
      expect(stats.deckCount, 7);
      expect(stats.sasTop5, 350);
    });

    test('rounds the sum and tolerates missing sas', () {
      final stats = BadgeStats.fromDecks([
        {'sas': 80.4},
        {'sas': 70.4},
        {'name': 'no sas'},
        {'sas': 'x'},
      ]);
      expect(stats.sasTop5, 151);
    });

    test('empty list', () {
      final stats = BadgeStats.fromDecks(const []);
      expect(stats.deckCount, 0);
      expect(stats.sasTop5, 0);
    });
  });

  group('inactive badges', () {
    test('stay chained whatever the stats', () {
      const stats = BadgeStats(deckCount: 500, sasTop5: 500);
      for (final badge in ForgeBadge.values.where((b) => !b.active)) {
        expect(stats.tier(badge), BadgeTier.chained);
        expect(stats.nextThreshold(badge), isNull);
      }
    });

    test('only decks, sas and tournament are active', () {
      expect(ForgeBadge.values.where((b) => b.active), [
        ForgeBadge.decks,
        ForgeBadge.sas,
        ForgeBadge.tournament,
      ]);
    });

    test('tournament tiers follow the points', () {
      for (final entry in {
        0: BadgeTier.chained,
        10: BadgeTier.unforged,
        50: BadgeTier.aember,
        200: BadgeTier.darkAember,
      }.entries) {
        final stats = BadgeStats(
          deckCount: 0,
          sasTop5: 0,
          tournamentPoints: entry.key,
        );
        expect(stats.tier(ForgeBadge.tournament), entry.value);
      }
    });
  });

  group('progress', () {
    test('missing and progress toward the next tier', () {
      const stats = BadgeStats(deckCount: 357, sasTop5: 357);
      expect(stats.missing(ForgeBadge.sas), 18);
      expect(stats.progress(ForgeBadge.sas), closeTo(0.952, 0.001));
    });

    test('last tier is full with no next threshold', () {
      const stats = BadgeStats(deckCount: 150, sasTop5: 0);
      expect(stats.nextThreshold(ForgeBadge.decks), isNull);
      expect(stats.missing(ForgeBadge.decks), isNull);
      expect(stats.progress(ForgeBadge.decks), 1);
    });
  });

  group('featuredBadge', () {
    test('null when nothing was achieved', () {
      const stats = BadgeStats(deckCount: 3, sasTop5: 100);
      expect(featuredBadge(stats, ''), isNull);
      expect(featuredBadge(stats, 'decks'), isNull);
    });

    test('returns the chosen badge when it is past chained', () {
      const stats = BadgeStats(deckCount: 150, sasTop5: 325);
      expect(featuredBadge(stats, 'sas'), ForgeBadge.sas);
    });

    test('falls back to the highest tier when the choice is chained', () {
      const stats = BadgeStats(deckCount: 50, sasTop5: 100);
      expect(featuredBadge(stats, 'sas'), ForgeBadge.decks);
    });

    test('falls back to the highest tier without a choice', () {
      const stats = BadgeStats(deckCount: 10, sasTop5: 375);
      expect(featuredBadge(stats, ''), ForgeBadge.sas);
    });

    test('ties are broken by enum order', () {
      const stats = BadgeStats(deckCount: 10, sasTop5: 325);
      expect(featuredBadge(stats, null), ForgeBadge.decks);
    });

    test('inactive badge ids never win', () {
      const stats = BadgeStats(deckCount: 10, sasTop5: 0);
      expect(featuredBadge(stats, 'trades'), ForgeBadge.decks);
    });

    test('unknown ids are tolerated', () {
      const stats = BadgeStats(deckCount: 10, sasTop5: 0);
      expect(featuredBadge(stats, 'nope'), ForgeBadge.decks);
      expect(ForgeBadge.fromId('nope'), isNull);
      expect(ForgeBadge.fromId(null), isNull);
    });
  });
}
