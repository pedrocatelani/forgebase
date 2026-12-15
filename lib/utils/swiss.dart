import 'dart:math';

class SwissPlayer {
  const SwissPlayer({
    required this.id,
    required this.name,
    this.uid = '',
    this.dropped = false,
    this.joinedOrder = 0,
  });

  final String id;
  final String name;
  final String uid;
  final bool dropped;
  final int joinedOrder;

  bool get hasAccount => uid.isNotEmpty;
}

class SwissMatch {
  const SwissMatch({
    required this.round,
    required this.table,
    required this.a,
    required this.b,
    this.status = 'pending',
    this.winner = '',
    this.keysA = 0,
    this.keysB = 0,
  });

  final int round;
  final int table;
  final String a;
  final String b;
  final String status;
  final String winner;
  final int keysA;
  final int keysB;

  String get id => 'r${round}t$table';
  bool get isBye => b.isEmpty;
  bool get confirmed => status == 'confirmed';
}

class Standing {
  Standing(this.player);

  final SwissPlayer player;
  int wins = 0;
  int losses = 0;
  int sos = 0;
  int sose = 0;
  int keyDiff = 0;
  int rank = 0;
  final List<String> opponents = [];
  bool hadBye = false;
}

int _compareBase(Standing x, Standing y) {
  var c = y.wins.compareTo(x.wins);
  if (c != 0) return c;
  c = y.sos.compareTo(x.sos);
  if (c != 0) return c;
  c = y.sose.compareTo(x.sose);
  if (c != 0) return c;
  return y.keyDiff.compareTo(x.keyDiff);
}

List<Standing> computeStandings(
  List<SwissPlayer> players,
  List<SwissMatch> matches,
) {
  final byId = {for (final p in players) p.id: Standing(p)};
  final headToHead = <String, int>{};

  for (final m in matches) {
    if (!m.confirmed) continue;
    final a = byId[m.a];
    if (a == null) continue;
    if (m.isBye) {
      a.wins++;
      a.hadBye = true;
      continue;
    }
    final b = byId[m.b];
    if (b == null) continue;
    a.opponents.add(b.player.id);
    b.opponents.add(a.player.id);
    a.keyDiff += m.keysA - m.keysB;
    b.keyDiff += m.keysB - m.keysA;
    final winnerIsA = m.winner == 'a';
    final winner = winnerIsA ? a : b;
    final loser = winnerIsA ? b : a;
    winner.wins++;
    loser.losses++;
    final key = '${winner.player.id}>${loser.player.id}';
    headToHead[key] = (headToHead[key] ?? 0) + 1;
  }

  for (final s in byId.values) {
    s.sos = s.opponents.fold(0, (sum, id) => sum + byId[id]!.wins);
  }
  for (final s in byId.values) {
    s.sose = s.opponents.fold(0, (sum, id) => sum + byId[id]!.sos);
  }

  int headToHeadOf(Standing x, Standing y) {
    final xy = headToHead['${x.player.id}>${y.player.id}'] ?? 0;
    final yx = headToHead['${y.player.id}>${x.player.id}'] ?? 0;
    return yx.compareTo(xy);
  }

  final sorted =
      byId.values.toList()..sort((x, y) {
        final c = _compareBase(x, y);
        if (c != 0) return c;
        final h = headToHeadOf(x, y);
        if (h != 0) return h;
        return x.player.joinedOrder.compareTo(y.player.joinedOrder);
      });

  for (var i = 0; i < sorted.length; i++) {
    sorted[i].rank = i + 1;
  }
  return sorted;
}

List<SwissMatch> pairNextRound(
  List<SwissPlayer> players,
  List<SwissMatch> matches,
  int round, {
  Random? random,
}) {
  final standings = computeStandings(players, matches);
  var pool = [
    for (final s in standings)
      if (!s.player.dropped) s,
  ];

  if (round <= 1) {
    pool = [...pool]..shuffle(random ?? Random());
  }

  String? byeId;
  if (pool.length.isOdd) {
    final candidates = pool.reversed.toList();
    final pick = candidates.firstWhere(
      (s) => !s.hadBye,
      orElse: () => candidates.first,
    );
    byeId = pick.player.id;
    pool = [
      for (final s in pool)
        if (s.player.id != byeId) s,
    ];
  }

  final played = <String>{};
  for (final m in matches) {
    if (m.isBye) continue;
    played
      ..add('${m.a}|${m.b}')
      ..add('${m.b}|${m.a}');
  }

  final n = pool.length;
  bool rematch(int i, int j) =>
      played.contains('${pool[i].player.id}|${pool[j].player.id}');

  List<List<int>>? search(int minRematchIndex) {
    final used = List<bool>.filled(n, false);
    final result = <List<int>>[];

    bool solve() {
      var i = 0;
      while (i < n && used[i]) {
        i++;
      }
      if (i == n) return true;
      used[i] = true;
      for (var j = i + 1; j < n; j++) {
        if (used[j]) continue;
        if (rematch(i, j) && j < minRematchIndex) continue;
        used[j] = true;
        result.add([i, j]);
        if (solve()) return true;
        result.removeLast();
        used[j] = false;
      }
      used[i] = false;
      return false;
    }

    return solve() ? result : null;
  }

  List<List<int>> pairs = const [];
  for (var t = n; t >= 0; t--) {
    final found = search(t);
    if (found != null) {
      pairs = found;
      break;
    }
  }

  final result = <SwissMatch>[];
  var table = 1;
  for (final p in pairs) {
    result.add(
      SwissMatch(
        round: round,
        table: table++,
        a: pool[p[0]].player.id,
        b: pool[p[1]].player.id,
      ),
    );
  }
  if (byeId != null) {
    result.add(
      SwissMatch(
        round: round,
        table: table,
        a: byeId,
        b: '',
        status: 'confirmed',
        winner: 'a',
      ),
    );
  }
  return result;
}

int suggestedRounds(int players) {
  var rounds = 0;
  var capacity = 1;
  while (capacity < players) {
    capacity *= 2;
    rounds++;
  }
  return rounds.clamp(1, 6);
}

List<int> awardTable(int accountCount) {
  if (accountCount < 4) return const [];
  if (accountCount >= 16) return const [18, 12, 6];
  if (accountCount >= 8) return const [12, 8, 4];
  return const [6, 4, 2];
}

Map<String, int> tournamentAwards(
  List<Standing> standings,
  int accountCount,
  int roundsPlayed,
) {
  final table = awardTable(accountCount);
  if (table.isEmpty || roundsPlayed < 3) return {};
  final awards = <String, int>{};
  for (var i = 0; i < 3 && i < standings.length; i++) {
    final uid = standings[i].player.uid;
    if (uid.isNotEmpty) awards[uid] = table[i];
  }
  return awards;
}

bool validResult(String winner, int keysWinner, int keysLoser) {
  return (winner == 'a' || winner == 'b') &&
      keysWinner >= 0 &&
      keysWinner <= 3 &&
      keysLoser >= 0 &&
      keysLoser <= 3 &&
      keysWinner >= keysLoser;
}
