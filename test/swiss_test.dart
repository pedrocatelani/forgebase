import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:forgebase/utils/swiss.dart';

const _names = {
  'pc': 'Pedro',
  'md': 'Marina',
  'mt': 'Marcos',
  'mn': 'Mário',
  'mc': 'Maria Clara',
  'la': 'Lucas',
  'bs': 'Bruna',
  'rl': 'Rafael',
};

List<SwissPlayer> _players() {
  final ids = _names.keys.toList();
  return [
    for (var i = 0; i < ids.length; i++)
      SwissPlayer(
        id: ids[i],
        name: _names[ids[i]]!,
        uid: ids[i] == 'la' || ids[i] == 'rl' ? '' : 'u_${ids[i]}',
        joinedOrder: i,
      ),
  ];
}

SwissMatch _m(int round, int table, String a, String b, int ka, int kb) {
  return SwissMatch(
    round: round,
    table: table,
    a: a,
    b: b,
    status: 'confirmed',
    winner: ka >= kb ? 'a' : 'b',
    keysA: ka,
    keysB: kb,
  );
}

List<SwissMatch> _rounds(int upTo) {
  final all = [
    _m(1, 1, 'pc', 'md', 3, 1),
    _m(1, 2, 'mt', 'mn', 3, 2),
    _m(1, 3, 'la', 'mc', 3, 0),
    _m(1, 4, 'bs', 'rl', 3, 2),
    _m(2, 1, 'pc', 'la', 3, 2),
    _m(2, 2, 'bs', 'mt', 3, 1),
    _m(2, 3, 'md', 'rl', 3, 0),
    _m(2, 4, 'mc', 'mn', 3, 1),
    _m(3, 1, 'pc', 'bs', 3, 2),
    _m(3, 2, 'md', 'la', 2, 2),
    _m(3, 3, 'mt', 'mc', 3, 2),
    _m(3, 4, 'rl', 'mn', 3, 1),
  ];
  return all.where((m) => m.round <= upTo).toList();
}

String _summary(Standing s) =>
    '${s.player.name} ${s.wins}-${s.losses} ${s.sos} ${s.sose} ${s.keyDiff}';

void main() {
  test('final standings follow the tiebreak order', () {
    final standings = computeStandings(_players(), _rounds(3));
    expect(standings.map(_summary).toList(), [
      'Pedro 3-0 5 17 4',
      'Bruna 2-1 6 12 2',
      'Marina 2-1 5 15 1',
      'Marcos 2-1 3 13 0',
      'Lucas 1-2 6 13 2',
      'Rafael 1-2 4 15 -2',
      'Maria Clara 1-2 3 13 -2',
      'Mário 0-3 4 10 -5',
    ]);
  });

  test('standings after round 2', () {
    final standings = computeStandings(_players(), _rounds(2));
    expect(standings.map((s) => s.player.name).toList(), [
      'Pedro',
      'Bruna',
      'Lucas',
      'Marina',
      'Marcos',
      'Maria Clara',
      'Rafael',
      'Mário',
    ]);
  });

  test('only confirmed matches count and bye is a win without opponent', () {
    final players = _players().take(3).toList();
    final matches = [
      _m(1, 1, 'pc', 'md', 3, 0),
      const SwissMatch(
        round: 1,
        table: 2,
        a: 'mt',
        b: '',
        status: 'confirmed',
        winner: 'a',
      ),
      const SwissMatch(
        round: 2,
        table: 1,
        a: 'md',
        b: 'mt',
        status: 'reported',
        winner: 'a',
        keysA: 3,
      ),
    ];
    final standings = computeStandings(players, matches);
    final mt = standings.firstWhere((s) => s.player.id == 'mt');
    expect(mt.wins, 1);
    expect(mt.opponents, isEmpty);
    expect(mt.keyDiff, 0);
    final md = standings.firstWhere((s) => s.player.id == 'md');
    expect(md.wins, 0);
  });

  test('head to head breaks a full tie', () {
    final players = [
      const SwissPlayer(id: 'x', name: 'X', joinedOrder: 0),
      const SwissPlayer(id: 'y', name: 'Y', joinedOrder: 1),
    ];
    final standings = computeStandings(players, [_m(1, 1, 'y', 'x', 3, 3)]);
    expect(standings.first.player.id, 'y');
  });

  test('pairing never repeats opponents when avoidable', () {
    final players = _players();
    var matches = <SwissMatch>[];
    final random = Random(7);
    for (var round = 1; round <= 3; round++) {
      final paired = pairNextRound(players, matches, round, random: random);
      expect(paired.length, 4);
      final confirmed = [
        for (final m in paired)
          SwissMatch(
            round: m.round,
            table: m.table,
            a: m.a,
            b: m.b,
            status: 'confirmed',
            winner: 'a',
            keysA: 3,
          ),
      ];
      matches = [...matches, ...confirmed];
    }
    final seen = <String>{};
    for (final m in matches) {
      final key = ([m.a, m.b]..sort()).join('|');
      expect(seen.add(key), isTrue, reason: 'rematch $key');
    }
  });

  test('round 2 pairs by standings', () {
    final paired = pairNextRound(_players(), _rounds(1), 2);
    expect(paired.map((m) => '${m.a}-${m.b}').toList(), [
      'la-pc',
      'mt-bs',
      'mn-rl',
      'md-mc',
    ]);
  });

  test('bye rotates and never repeats', () {
    final players = [
      for (var i = 0; i < 5; i++)
        SwissPlayer(id: 'p$i', name: 'P$i', joinedOrder: i),
    ];
    var matches = <SwissMatch>[];
    final byes = <String>[];
    for (var round = 1; round <= 5; round++) {
      final paired = pairNextRound(players, matches, round, random: Random(3));
      final bye = paired.where((m) => m.isBye).toList();
      expect(bye.length, 1);
      byes.add(bye.single.a);
      matches = [
        ...matches,
        for (final m in paired)
          SwissMatch(
            round: m.round,
            table: m.table,
            a: m.a,
            b: m.b,
            status: 'confirmed',
            winner: 'a',
            keysA: m.isBye ? 0 : 3,
          ),
      ];
    }
    expect(byes.toSet().length, 5);
  });

  test('dropped players are not paired', () {
    final players = [
      for (var i = 0; i < 6; i++)
        SwissPlayer(id: 'p$i', name: 'P$i', joinedOrder: i, dropped: i == 5),
    ];
    final paired = pairNextRound(players, const [], 1, random: Random(1));
    final ids = paired.expand((m) => [m.a, m.b]).toSet();
    expect(ids.contains('p5'), isFalse);
    expect(paired.where((m) => m.isBye).length, 1);
  });

  test('forced rematch is accepted when unavoidable', () {
    final players = [
      const SwissPlayer(id: 'a', name: 'A', joinedOrder: 0),
      const SwissPlayer(id: 'b', name: 'B', joinedOrder: 1),
    ];
    final paired = pairNextRound(players, [_m(1, 1, 'a', 'b', 3, 0)], 2);
    expect(paired.length, 1);
    expect(paired.single.isBye, isFalse);
  });

  group('awards', () {
    List<Standing> standings(int n, {Set<int> guests = const {}}) {
      return [
        for (var i = 0; i < n; i++)
          Standing(
            SwissPlayer(
              id: 'p$i',
              name: 'P$i',
              uid: guests.contains(i) ? '' : 'u$i',
            ),
          ),
      ];
    }

    test('below 4 accounts gives nothing', () {
      expect(tournamentAwards(standings(3), 3, 3), isEmpty);
    });

    test('tiers', () {
      expect(tournamentAwards(standings(6), 6, 3), {'u0': 6, 'u1': 4, 'u2': 2});
      expect(tournamentAwards(standings(8), 8, 3), {
        'u0': 12,
        'u1': 8,
        'u2': 4,
      });
      expect(tournamentAwards(standings(16), 16, 4), {
        'u0': 18,
        'u1': 12,
        'u2': 6,
      });
    });

    test('guest in top 3 gets nothing and does not shift points', () {
      expect(tournamentAwards(standings(8, guests: {1}), 7, 3), {
        'u0': 6,
        'u2': 2,
      });
    });

    test('fewer than 3 rounds gives nothing', () {
      expect(tournamentAwards(standings(8), 8, 2), isEmpty);
    });
  });

  test('validResult', () {
    expect(validResult('a', 3, 1), isTrue);
    expect(validResult('b', 2, 2), isTrue);
    expect(validResult('a', 1, 2), isFalse);
    expect(validResult('a', 4, 0), isFalse);
    expect(validResult('a', 3, -1), isFalse);
    expect(validResult('', 3, 0), isFalse);
  });

  test('suggestedRounds', () {
    const expected = {
      2: 1,
      3: 2,
      4: 2,
      5: 3,
      8: 3,
      9: 4,
      16: 4,
      17: 5,
      32: 5,
      33: 6,
      200: 6,
    };
    expected.forEach((n, r) => expect(suggestedRounds(n), r, reason: '$n'));
    expect(suggestedRounds(1), 1);
  });
}
