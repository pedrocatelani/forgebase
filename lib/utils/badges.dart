import 'dart:ui' show Color;

enum BadgeTier {
  chained('chained', 'CHAINED', Color(0xFFA9A4BC)),
  unforged('unforged', 'UNFORGED', Color(0xFFD9D7E3)),
  aember('aember', 'AEMBER', Color(0xFFFFC23D)),
  darkAember('dark_aember', 'DARK_AEMBER', Color(0xFFD3A0FF));

  const BadgeTier(this.fileSuffix, this.key, this.color);

  final String fileSuffix;
  final String key;
  final Color color;

  String get labelKey => 'BADGES.TIER.$key';
  bool get achieved => this != chained;
}

enum ForgeBadge {
  decks('decks', [10, 50, 150], true),
  sas('sas', [325, 375, 425], true),
  tournament('tournament', [10, 50, 200], true),
  gas('gas', [], false),
  trades('trades', [1, 10, 50], false),
  sales('sales', [1, 10, 50], false);

  const ForgeBadge(this.id, this.thresholds, this.active);

  final String id;
  final List<int> thresholds;
  final bool active;

  String get nameKey => 'BADGES.NAME.${id.toUpperCase()}';
  String get descriptionKey => 'BADGES.DESC.${id.toUpperCase()}';

  static ForgeBadge? fromId(String? id) {
    for (final badge in values) {
      if (badge.id == id) return badge;
    }
    return null;
  }
}

class BadgeStats {
  const BadgeStats({
    required this.deckCount,
    required this.sasTop5,
    this.tournamentPoints = 0,
  });

  factory BadgeStats.fromDecks(
    Iterable<Map<dynamic, dynamic>> decks, {
    int tournamentPoints = 0,
  }) {
    final sasValues = <num>[];
    var count = 0;
    for (final deck in decks) {
      count++;
      final sas = deck['sas'];
      sasValues.add(sas is num ? sas : 0);
    }
    sasValues.sort((a, b) => b.compareTo(a));
    final top = sasValues.take(5).fold<num>(0, (sum, value) => sum + value);
    return BadgeStats(
      deckCount: count,
      sasTop5: top.round(),
      tournamentPoints: tournamentPoints,
    );
  }

  final int deckCount;
  final int sasTop5;
  final int tournamentPoints;

  int value(ForgeBadge badge) {
    switch (badge) {
      case ForgeBadge.decks:
        return deckCount;
      case ForgeBadge.sas:
        return sasTop5;
      case ForgeBadge.tournament:
        return tournamentPoints;
      default:
        return 0;
    }
  }

  BadgeTier tier(ForgeBadge badge) {
    if (!badge.active) return BadgeTier.chained;
    final current = value(badge);
    var reached = 0;
    for (final threshold in badge.thresholds) {
      if (current >= threshold) reached++;
    }
    return BadgeTier.values[reached];
  }

  int? nextThreshold(ForgeBadge badge) {
    if (!badge.active) return null;
    final index = tier(badge).index;
    return index < badge.thresholds.length ? badge.thresholds[index] : null;
  }

  int? missing(ForgeBadge badge) {
    final next = nextThreshold(badge);
    return next == null ? null : next - value(badge);
  }

  double progress(ForgeBadge badge) {
    if (!badge.active) return 0;
    final next = nextThreshold(badge);
    if (next == null) return 1;
    return (value(badge) / next).clamp(0.0, 1.0);
  }
}

ForgeBadge? featuredBadge(BadgeStats stats, String? chosenId) {
  final chosen = ForgeBadge.fromId(chosenId);
  if (chosen != null && stats.tier(chosen).achieved) return chosen;

  ForgeBadge? best;
  for (final badge in ForgeBadge.values) {
    final tier = stats.tier(badge);
    if (!tier.achieved) continue;
    if (best == null || tier.index > stats.tier(best).index) best = badge;
  }
  return best;
}
