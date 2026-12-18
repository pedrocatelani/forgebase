import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:forgebase/utils/badges.dart';
import 'package:forgebase/utils/swiss.dart';
import 'package:forgebase/utils/translate.dart';

const tournamentCodeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const tournamentCodeLength = 5;

String normalizeTournamentCode(String input) =>
    input.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

bool isValidTournamentCode(String code) => RegExp(
  '^[$tournamentCodeAlphabet]{$tournamentCodeLength}\$',
).hasMatch(code);

String tournamentError(Object error) {
  if (error is TournamentException) return translate(error.key);
  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return translate('TOURNAMENT.ERROR_PERMISSION');
      case 'unavailable':
      case 'network-request-failed':
        return translate('TOURNAMENT.ERROR_OFFLINE');
    }
  }
  return translate('TOURNAMENT.ERROR_GENERIC');
}

class TournamentException implements Exception {
  const TournamentException(this.key);
  final String key;
}

int _int(Object? value) => value is num ? value.toInt() : 0;
String _str(Object? value) => value is String ? value : '';
DateTime? _date(Object? value) => value is Timestamp ? value.toDate() : null;

class Tournament {
  const Tournament({
    required this.code,
    required this.name,
    required this.date,
    required this.ownerUid,
    required this.ownerName,
    required this.status,
    required this.rounds,
    required this.currentRound,
    required this.sealed,
    required this.fee,
    required this.pixKey,
    required this.playerUids,
    required this.awards,
    required this.createdAt,
  });

  factory Tournament.fromMap(String code, Map<String, dynamic> data) {
    final awards = data['awards'];
    final players = data['player_uids'];
    final fee = data['fee'];
    return Tournament(
      code: code,
      name: _str(data['name']),
      date: _date(data['date']),
      ownerUid: _str(data['owner_uid']),
      ownerName: _str(data['owner_name']),
      status: _str(data['status']),
      rounds: _int(data['rounds']),
      currentRound: _int(data['current_round']),
      sealed: data['sealed'] == true,
      fee: fee is num ? fee : null,
      pixKey: _str(data['pix_key']),
      playerUids: players is List ? players.whereType<String>().toList() : [],
      awards:
          awards is Map
              ? {for (final e in awards.entries) '${e.key}': _int(e.value)}
              : {},
      createdAt: _date(data['created_at']),
    );
  }

  final String code;
  final String name;
  final DateTime? date;
  final String ownerUid;
  final String ownerName;
  final String status;
  final int rounds;
  final int currentRound;
  final bool sealed;
  final num? fee;
  final String pixKey;
  final List<String> playerUids;
  final Map<String, int> awards;
  final DateTime? createdAt;

  bool get isOpen => status == 'open';
  bool get isRunning => status == 'running';
  bool get isFinished => status == 'finished';
  bool get hasFee => fee != null && fee! > 0;
  bool isOwner(String? uid) => uid != null && uid == ownerUid;
  DateTime get sortDate =>
      date ?? createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
}

class TournamentPlayer {
  const TournamentPlayer({
    required this.id,
    required this.name,
    required this.uid,
    required this.deckId,
    required this.deckName,
    required this.deckExpansion,
    required this.deckSas,
    required this.dropped,
    required this.joinedAt,
  });

  factory TournamentPlayer.fromMap(String id, Map<String, dynamic> data) {
    final sas = data['deck_sas'];
    return TournamentPlayer(
      id: id,
      name: _str(data['name']),
      uid: _str(data['uid']),
      deckId: _str(data['deck_id']),
      deckName: _str(data['deck_name']),
      deckExpansion: _str(data['deck_expansion']),
      deckSas: sas is num ? sas : 0,
      dropped: data['dropped'] == true,
      joinedAt: _date(data['joined_at']),
    );
  }

  final String id;
  final String name;
  final String uid;
  final String deckId;
  final String deckName;
  final String deckExpansion;
  final num deckSas;
  final bool dropped;
  final DateTime? joinedAt;

  bool get hasAccount => uid.isNotEmpty;
  bool get hasDeck => deckName.isNotEmpty;
}

class TournamentMatch {
  const TournamentMatch({
    required this.id,
    required this.round,
    required this.table,
    required this.a,
    required this.b,
    required this.aUid,
    required this.bUid,
    required this.status,
    required this.winner,
    required this.keysA,
    required this.keysB,
    required this.reportedBy,
  });

  factory TournamentMatch.fromMap(String id, Map<String, dynamic> data) {
    return TournamentMatch(
      id: id,
      round: _int(data['round']),
      table: _int(data['table']),
      a: _str(data['a']),
      b: _str(data['b']),
      aUid: _str(data['a_uid']),
      bUid: _str(data['b_uid']),
      status: _str(data['status']),
      winner: _str(data['winner']),
      keysA: _int(data['keys_a']),
      keysB: _int(data['keys_b']),
      reportedBy: _str(data['reported_by']),
    );
  }

  final String id;
  final int round;
  final int table;
  final String a;
  final String b;
  final String aUid;
  final String bUid;
  final String status;
  final String winner;
  final int keysA;
  final int keysB;
  final String reportedBy;

  bool get isBye => b.isEmpty;
  bool get isPending => status == 'pending';
  bool get isReported => status == 'reported';
  bool get isConfirmed => status == 'confirmed';
  bool get isDisputed => status == 'disputed';

  bool involves(String? uid) =>
      uid != null && uid.isNotEmpty && (uid == aUid || uid == bUid);

  SwissMatch toSwiss() => SwissMatch(
    round: round,
    table: table,
    a: a,
    b: b,
    status: status,
    winner: winner,
    keysA: keysA,
    keysB: keysB,
  );
}

List<SwissPlayer> toSwissPlayers(List<TournamentPlayer> players) {
  final sorted = [...players]..sort((x, y) {
    final dx = x.joinedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final dy = y.joinedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final c = dx.compareTo(dy);
    return c != 0 ? c : x.id.compareTo(y.id);
  });
  return [
    for (var i = 0; i < sorted.length; i++)
      SwissPlayer(
        id: sorted[i].id,
        name: sorted[i].name,
        uid: sorted[i].uid,
        dropped: sorted[i].dropped,
        joinedOrder: i,
      ),
  ];
}

BadgeTier sealedTierForPlace(int place) {
  if (place == 1) return BadgeTier.darkAember;
  if (place == 2 || place == 3) return BadgeTier.aember;
  return BadgeTier.unforged;
}

class SealedDeck {
  const SealedDeck({
    required this.id,
    required this.code,
    required this.name,
    required this.uid,
    required this.place,
    required this.wins,
    required this.losses,
    required this.players,
    required this.date,
  });

  factory SealedDeck.fromMap(String id, Map<String, dynamic> data) {
    return SealedDeck(
      id: id,
      code: _str(data['code']),
      name: _str(data['name']),
      uid: _str(data['uid']),
      place: _int(data['place']),
      wins: _int(data['wins']),
      losses: _int(data['losses']),
      players: _int(data['players']),
      date: _date(data['date']),
    );
  }

  final String id;
  final String code;
  final String name;
  final String uid;
  final int place;
  final int wins;
  final int losses;
  final int players;
  final DateTime? date;

  BadgeTier get tier => sealedTierForPlace(place);
}

class SealedPlacement {
  const SealedPlacement({
    required this.place,
    required this.wins,
    required this.losses,
    required this.players,
  });

  final int place;
  final int wins;
  final int losses;
  final int players;
}

class SealedScanArgs {
  const SealedScanArgs({
    required this.code,
    required this.name,
    required this.place,
    this.openManual = false,
  });

  final String code;
  final String name;
  final int place;
  final bool openManual;
}

class SealedVaultArgs {
  const SealedVaultArgs({required this.id, required this.sealed});

  final String id;
  final SealedScanArgs sealed;
}

class TournamentService {
  TournamentService({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _tournaments =>
      _db.collection('tournaments');

  DocumentReference<Map<String, dynamic>> _doc(String code) =>
      _tournaments.doc(code);

  User get _user {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw const TournamentException('TOURNAMENT.ERROR_GENERIC');
    }
    return user;
  }

  String _displayName(User user) {
    final name = (user.displayName ?? '').trim();
    final value = name.isEmpty ? (user.email ?? '') : name;
    return value.length > 100 ? value.substring(0, 100) : value;
  }

  String generateCode([Random? random]) {
    final rng = random ?? Random.secure();
    return String.fromCharCodes([
      for (var i = 0; i < tournamentCodeLength; i++)
        tournamentCodeAlphabet.codeUnitAt(
          rng.nextInt(tournamentCodeAlphabet.length),
        ),
    ]);
  }

  Future<int> pointsOf(String uid) async {
    final snapshot =
        await _tournaments.where('awarded_uids', arrayContains: uid).get();
    var total = 0;
    for (final doc in snapshot.docs) {
      final awards = doc.data()['awards'];
      if (awards is Map) total += _int(awards[uid]);
    }
    return total;
  }

  Stream<Tournament?> tournamentStream(String code) {
    return _doc(code).snapshots().map((snapshot) {
      final data = snapshot.data();
      return data == null ? null : Tournament.fromMap(snapshot.id, data);
    });
  }

  Stream<List<TournamentPlayer>> playersStream(String code) {
    final Stream<QuerySnapshot<Map<String, dynamic>>> stream =
        _doc(code).collection('players').snapshots();
    return stream.map(
      (snapshot) => [
        for (final doc in snapshot.docs)
          TournamentPlayer.fromMap(doc.id, doc.data()),
      ]..sort(
        (x, y) => (x.joinedAt ?? DateTime(9999)).compareTo(
          y.joinedAt ?? DateTime(9999),
        ),
      ),
    );
  }

  Stream<List<TournamentMatch>> matchesStream(String code) {
    final Stream<QuerySnapshot<Map<String, dynamic>>> stream =
        _doc(code).collection('matches').snapshots();
    return stream.map(
      (snapshot) => [
        for (final doc in snapshot.docs)
          TournamentMatch.fromMap(doc.id, doc.data()),
      ],
    );
  }

  Future<Tournament?> getTournament(String code) async {
    final snapshot = await _doc(code).get();
    final data = snapshot.data();
    return data == null ? null : Tournament.fromMap(snapshot.id, data);
  }

  Future<List<TournamentPlayer>> getPlayers(String code) async {
    final snapshot = await _doc(code).collection('players').get();
    return [
      for (final doc in snapshot.docs)
        TournamentPlayer.fromMap(doc.id, doc.data()),
    ];
  }

  Future<List<TournamentMatch>> getMatches(String code, {int? round}) async {
    Query<Map<String, dynamic>> query = _doc(code).collection('matches');
    if (round != null) query = query.where('round', isEqualTo: round);
    final snapshot = await query.get();
    return [
      for (final doc in snapshot.docs)
        TournamentMatch.fromMap(doc.id, doc.data()),
    ];
  }

  Future<List<Tournament>> myTournaments() async {
    final uid = _user.uid;
    final results = await Future.wait([
      _tournaments.where('player_uids', arrayContains: uid).get(),
      _tournaments.where('owner_uid', isEqualTo: uid).get(),
    ]);
    final byCode = <String, Tournament>{};
    for (final snapshot in results) {
      for (final doc in snapshot.docs) {
        byCode[doc.id] = Tournament.fromMap(doc.id, doc.data());
      }
    }
    return byCode.values.toList()
      ..sort((x, y) => y.sortDate.compareTo(x.sortDate));
  }

  Future<String> create({
    required String name,
    required DateTime? date,
    required int rounds,
    required bool sealed,
    required num? fee,
    required String pixKey,
    required bool play,
    TournamentPlayer? self,
  }) async {
    final user = _user;
    for (var attempt = 0; attempt < 10; attempt++) {
      final code = generateCode();
      final reference = _doc(code);
      final created = await _db.runTransaction<bool>((transaction) async {
        final existing = await transaction.get(reference);
        if (existing.exists) return false;
        transaction.set(reference, {
          'name': name.trim(),
          'date': date == null ? null : Timestamp.fromDate(date),
          'owner_uid': user.uid,
          'owner_name': _displayName(user),
          'status': 'open',
          'rounds': rounds,
          'current_round': 0,
          'sealed': sealed,
          'fee': fee,
          'pix_key': fee == null ? '' : pixKey.trim(),
          'player_uids': play ? [user.uid] : <String>[],
          'awards': <String, dynamic>{},
          'awarded_uids': <String>[],
          'created_at': FieldValue.serverTimestamp(),
          'updated_at': FieldValue.serverTimestamp(),
        });
        return true;
      });
      if (created) {
        if (play) {
          await reference
              .collection('players')
              .doc(user.uid)
              .set(
                _playerData(
                  name: _displayName(user),
                  uid: user.uid,
                  deck: null,
                ),
              );
        }
        return code;
      }
    }
    throw const TournamentException('TOURNAMENT.ERROR_GENERIC');
  }

  Future<void> updateInfo(
    String code, {
    required String name,
    required DateTime? date,
    required int rounds,
    required bool sealed,
    required num? fee,
    required String pixKey,
  }) {
    return _doc(code).update({
      'name': name.trim(),
      'date': date == null ? null : Timestamp.fromDate(date),
      'rounds': rounds,
      'sealed': sealed,
      'fee': fee,
      'pix_key': fee == null ? '' : pixKey.trim(),
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setRounds(String code, int rounds) {
    return _doc(
      code,
    ).update({'rounds': rounds, 'updated_at': FieldValue.serverTimestamp()});
  }

  Map<String, dynamic> _playerData({
    required String name,
    required String uid,
    required Map<String, dynamic>? deck,
  }) {
    final sas = deck?['sas'];
    return {
      'name': name.length > 100 ? name.substring(0, 100) : name,
      'uid': uid,
      'deck_id': _str(deck?['vaulId']),
      'deck_name': _str(deck?['name']),
      'deck_expansion': _str(deck?['expansion']),
      'deck_sas': sas is num ? sas : 0,
      'dropped': false,
      'joined_at': FieldValue.serverTimestamp(),
    };
  }

  Future<void> join(Tournament tournament, {Map<String, dynamic>? deck}) async {
    final user = _user;
    if (!tournament.isOpen) {
      throw const TournamentException('TOURNAMENT.ERROR_NOT_OPEN');
    }
    final reference = _doc(tournament.code);
    final batch = _db.batch();
    batch.set(
      reference.collection('players').doc(user.uid),
      _playerData(
        name: _displayName(user),
        uid: user.uid,
        deck: tournament.sealed ? null : deck,
      ),
    );
    batch.update(reference, {
      'player_uids': FieldValue.arrayUnion([user.uid]),
      'updated_at': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  Future<void> leave(String code) async {
    final user = _user;
    final reference = _doc(code);
    final batch = _db.batch();
    batch.delete(reference.collection('players').doc(user.uid));
    batch.update(reference, {
      'player_uids': FieldValue.arrayRemove([user.uid]),
      'updated_at': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  Future<void> setDeck(
    String code,
    String playerId,
    Map<String, dynamic>? deck,
  ) {
    final sas = deck?['sas'];
    return _doc(code).collection('players').doc(playerId).update({
      'deck_id': _str(deck?['vaulId']),
      'deck_name': _str(deck?['name']),
      'deck_expansion': _str(deck?['expansion']),
      'deck_sas': sas is num ? sas : 0,
    });
  }

  Future<SealedDeck?> sealedDeck(String vaulId) async {
    if (vaulId.isEmpty) return null;
    final snapshot = await _db.collection('sealed_decks').doc(vaulId).get();
    final data = snapshot.data();
    return data == null ? null : SealedDeck.fromMap(snapshot.id, data);
  }

  Future<bool> sealedDeckExists(String vaulId) async {
    final snapshot = await _db.collection('sealed_decks').doc(vaulId).get();
    return snapshot.exists;
  }

  Future<SealedPlacement?> placementOf(Tournament t, String uid) async {
    final results = await Future.wait([getPlayers(t.code), getMatches(t.code)]);
    final players = results[0] as List<TournamentPlayer>;
    final matches = results[1] as List<TournamentMatch>;
    final standings = computeStandings(toSwissPlayers(players), [
      for (final m in matches) m.toSwiss(),
    ]);
    for (final s in standings) {
      if (s.player.uid == uid) {
        return SealedPlacement(
          place: s.rank,
          wins: s.wins,
          losses: s.losses,
          players: players.length,
        );
      }
    }
    return null;
  }

  Future<bool> hasPendingSealedDeck(Tournament t) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || !t.isFinished || !t.sealed) return false;
    if (!t.playerUids.contains(uid)) return false;
    final snapshot = await _doc(t.code).collection('players').doc(uid).get();
    final data = snapshot.data();
    return data != null && _str(data['deck_id']).isEmpty;
  }

  Future<void> linkSealedDeck(Tournament t, Map<String, dynamic> deck) async {
    final uid = _user.uid;
    final newId = _str(deck['vaulId']);
    if (newId.isEmpty || !t.isFinished || !t.sealed) {
      throw const TournamentException('TOURNAMENT.ERROR_GENERIC');
    }
    final playerRef = _doc(t.code).collection('players').doc(uid);
    final playerSnapshot = await playerRef.get();
    final player = playerSnapshot.data();
    if (player == null) {
      throw const TournamentException('TOURNAMENT.ERROR_GENERIC');
    }
    final oldId = _str(player['deck_id']);
    if (oldId == newId) return;
    final sealedRef = _db.collection('sealed_decks').doc(newId);
    if ((await sealedRef.get()).exists) {
      throw const TournamentException('TOURNAMENT.SEALED_DECK_USED');
    }
    final placement = await placementOf(t, uid);
    if (placement == null) {
      throw const TournamentException('TOURNAMENT.ERROR_GENERIC');
    }
    final sas = deck['sas'];
    final batch = _db.batch();
    batch.set(sealedRef, {
      'code': t.code,
      'name': t.name,
      'uid': uid,
      'place': placement.place,
      'wins': placement.wins,
      'losses': placement.losses,
      'players': placement.players,
      'date': Timestamp.fromDate(t.date ?? t.createdAt ?? DateTime.now()),
      'linked_at': FieldValue.serverTimestamp(),
    });
    batch.update(playerRef, {
      'deck_id': newId,
      'deck_name': _str(deck['name']),
      'deck_expansion': _str(deck['expansion']),
      'deck_sas': sas is num ? sas : 0,
    });
    if (oldId.isNotEmpty) {
      batch.delete(_db.collection('sealed_decks').doc(oldId));
    }
    await batch.commit();
  }

  Future<void> addAccountPlayer(
    String code, {
    required String uid,
    required String name,
  }) async {
    final reference = _doc(code);
    final batch = _db.batch();
    batch.set(
      reference.collection('players').doc(uid),
      _playerData(name: name, uid: uid, deck: null),
    );
    batch.update(reference, {
      'player_uids': FieldValue.arrayUnion([uid]),
      'updated_at': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  Future<void> addGuest(String code, String name) {
    final id = 'g_${_randomId()}';
    return _doc(code)
        .collection('players')
        .doc(id)
        .set(_playerData(name: name.trim(), uid: '', deck: null));
  }

  String _randomId() {
    final rng = Random.secure();
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return String.fromCharCodes([
      for (var i = 0; i < 12; i++) chars.codeUnitAt(rng.nextInt(chars.length)),
    ]);
  }

  Future<void> removePlayer(String code, TournamentPlayer player) async {
    final reference = _doc(code);
    final batch = _db.batch();
    batch.delete(reference.collection('players').doc(player.id));
    if (player.hasAccount) {
      batch.update(reference, {
        'player_uids': FieldValue.arrayRemove([player.uid]),
        'updated_at': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  Future<void> drop(String code, String playerId) {
    return _doc(
      code,
    ).collection('players').doc(playerId).update({'dropped': true});
  }

  Map<String, dynamic> _matchData(
    SwissMatch match,
    Map<String, TournamentPlayer> players,
  ) {
    return {
      'round': match.round,
      'table': match.table,
      'a': match.a,
      'b': match.b,
      'a_uid': players[match.a]?.uid ?? '',
      'b_uid': players[match.b]?.uid ?? '',
      'status': match.status,
      'winner': match.winner,
      'keys_a': match.keysA,
      'keys_b': match.keysB,
      'reported_by': '',
    };
  }

  Future<void> start(String code) async {
    final tournament = await getTournament(code);
    if (tournament == null) {
      throw const TournamentException('TOURNAMENT.ERROR_NOT_FOUND');
    }
    if (!tournament.isOpen) {
      throw const TournamentException('TOURNAMENT.ERROR_NOT_OPEN');
    }
    final players = await getPlayers(code);
    if (players.length < 2) {
      throw const TournamentException('TOURNAMENT.ERROR_MIN_PLAYERS');
    }
    final byId = {for (final p in players) p.id: p};
    final matches = pairNextRound(toSwissPlayers(players), const [], 1);
    final reference = _doc(code);
    final batch = _db.batch();
    batch.update(reference, {
      'status': 'running',
      'current_round': 1,
      'updated_at': FieldValue.serverTimestamp(),
    });
    for (final match in matches) {
      batch.set(
        reference.collection('matches').doc(match.id),
        _matchData(match, byId),
      );
    }
    await batch.commit();
  }

  Future<void> report(
    String code,
    TournamentMatch match, {
    required String winner,
    required int keysA,
    required int keysB,
  }) {
    return _doc(code).collection('matches').doc(match.id).update({
      'winner': winner,
      'keys_a': keysA,
      'keys_b': keysB,
      'status': 'reported',
      'reported_by': _user.uid,
    });
  }

  Future<void> confirm(String code, TournamentMatch match) {
    return _doc(
      code,
    ).collection('matches').doc(match.id).update({'status': 'confirmed'});
  }

  Future<void> dispute(String code, TournamentMatch match) {
    return _doc(
      code,
    ).collection('matches').doc(match.id).update({'status': 'disputed'});
  }

  Future<void> decide(
    String code,
    TournamentMatch match, {
    required String winner,
    required int keysA,
    required int keysB,
  }) {
    return _doc(code).collection('matches').doc(match.id).update({
      'winner': winner,
      'keys_a': keysA,
      'keys_b': keysB,
      'status': 'confirmed',
      'reported_by': _user.uid,
    });
  }

  Future<void> closeRound(String code) async {
    final tournament = await getTournament(code);
    if (tournament == null) {
      throw const TournamentException('TOURNAMENT.ERROR_NOT_FOUND');
    }
    if (!tournament.isRunning) {
      throw const TournamentException('TOURNAMENT.ERROR_NOT_RUNNING');
    }
    final results = await Future.wait([getPlayers(code), getMatches(code)]);
    final players = results[0] as List<TournamentPlayer>;
    final matches = results[1] as List<TournamentMatch>;
    final current = matches.where((m) => m.round == tournament.currentRound);
    if (current.isEmpty || current.any((m) => !m.isConfirmed)) {
      throw const TournamentException('TOURNAMENT.ERROR_ROUND_OPEN');
    }

    final swissPlayers = toSwissPlayers(players);
    final swissMatches = [for (final m in matches) m.toSwiss()];
    final reference = _doc(code);
    final batch = _db.batch();

    if (tournament.currentRound < tournament.rounds) {
      final next = tournament.currentRound + 1;
      final byId = {for (final p in players) p.id: p};
      for (final match in pairNextRound(swissPlayers, swissMatches, next)) {
        batch.set(
          reference.collection('matches').doc(match.id),
          _matchData(match, byId),
        );
      }
      batch.update(reference, {
        'current_round': next,
        'updated_at': FieldValue.serverTimestamp(),
      });
    } else {
      final standings = computeStandings(swissPlayers, swissMatches);
      final accounts = players.where((p) => p.hasAccount).length;
      final awards = tournamentAwards(
        standings,
        accounts,
        tournament.currentRound,
      );
      batch.update(reference, {
        'status': 'finished',
        'awards': awards,
        'awarded_uids': awards.keys.toList(),
        'updated_at': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  Future<void> cancel(String code) async {
    final reference = _doc(code);
    for (final name in ['matches', 'players']) {
      final snapshot = await reference.collection(name).get();
      for (var i = 0; i < snapshot.docs.length; i += 400) {
        final batch = _db.batch();
        for (final doc in snapshot.docs.skip(i).take(400)) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }
    }
    await reference.delete();
  }
}
