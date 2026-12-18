import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:forgebase/theme/forge_theme.dart';
import 'package:forgebase/theme/theme_controller.dart';
import 'package:forgebase/utils/_firebase_collections.dart';
import 'package:forgebase/utils/star_aember.dart';
import 'package:forgebase/utils/tournaments.dart';

class StarAemberException implements Exception {
  const StarAemberException(this.reason);
  final String reason;
}

class StarAemberService {
  StarAemberService({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  User get _user {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw const StarAemberException('no-user');
    return user;
  }

  DocumentReference<Map<String, dynamic>> _profile(String uid) =>
      _db.collection('profiles').doc(uid);

  List<HouseTheme> _ownedFrom(Map<String, dynamic>? data) {
    final raw = data?['owned_themes'];
    if (raw is! List) return [];
    return {
      for (final id in raw)
        if (HouseTheme.fromId(id) != HouseTheme.padrao) HouseTheme.fromId(id),
    }.toList();
  }

  Future<List<HouseTheme>> ownedThemes([String? uid]) async {
    final snapshot = await _profile(uid ?? _user.uid).get();
    return _ownedFrom(snapshot.data());
  }

  Future<StarAemberSummary> summary() async {
    final user = _user;
    final uid = user.uid;
    final email = user.email ?? '';
    final tournaments = _db.collection('tournaments');

    final results = await Future.wait([
      _db
          .collection('decks')
          .where('user_email', isEqualTo: email)
          .count()
          .get(),
      tournaments.where('player_uids', arrayContains: uid).get(),
      tournaments.where('owner_uid', isEqualTo: uid).get(),
      _profile(uid).get(),
    ]);

    final deckCount = (results[0] as AggregateQuerySnapshot).count ?? 0;
    final playedDocs = (results[1] as QuerySnapshot<Map<String, dynamic>>).docs;
    final ownedDocs = (results[2] as QuerySnapshot<Map<String, dynamic>>).docs;
    final profile = results[3] as DocumentSnapshot<Map<String, dynamic>>;

    var played = 0;
    final podiums = <int>[];
    for (final doc in playedDocs) {
      final tournament = Tournament.fromMap(doc.id, doc.data());
      if (!tournament.isFinished) continue;
      played++;
      final place = placeFromAwards(tournament.awards, uid);
      if (place > 0) podiums.add(place);
    }

    final finishedOwned = [
      for (final doc in ownedDocs)
        if (Tournament.fromMap(doc.id, doc.data()).isFinished) doc.reference,
    ];
    final counts = await Future.wait([
      for (final reference in finishedOwned)
        reference.collection('players').count().get(),
    ]);
    final organized =
        counts.where((c) => countsAsOrganized(c.count ?? 0)).length;

    return StarAemberSummary(
      deckCount: deckCount,
      played: played,
      podiums: podiums,
      organized: organized,
      owned: _ownedFrom(profile.data()),
    );
  }

  Future<void> applyProfileTheme() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final snapshot = await _profile(user.uid).get();
    final data = snapshot.data();
    if (data == null) return;
    final theme = HouseTheme.fromId(data['theme']);
    if (theme != ThemeController.instance.current) {
      await ThemeController.instance.apply(theme);
    }
  }

  Future<void> _ensureProfile(
    DocumentReference<Map<String, dynamic>> ref,
  ) async {
    if (!(await ref.get()).exists) await FirebaseColletion().syncProfile();
  }

  Future<void> buyTheme(HouseTheme theme) async {
    if (theme.isFree) throw const StarAemberException('free');
    final uid = _user.uid;
    final current = await summary();
    if (current.owns(theme)) throw const StarAemberException('owned');
    if (!current.canAfford(theme)) {
      throw const StarAemberException('insufficient');
    }
    final ref = _profile(uid);
    await _ensureProfile(ref);
    await ref.update({
      'owned_themes': FieldValue.arrayUnion([theme.id]),
      'theme': theme.id,
      'updated_at': FieldValue.serverTimestamp(),
    });
    await ThemeController.instance.apply(theme);
  }

  Future<void> setTheme(HouseTheme theme) async {
    final uid = _user.uid;
    final ref = _profile(uid);
    if (!theme.isFree) {
      final owned = await ownedThemes(uid);
      if (!owned.contains(theme)) throw const StarAemberException('not-owned');
    }
    await _ensureProfile(ref);
    await ref.update({
      'theme': theme.id,
      'updated_at': FieldValue.serverTimestamp(),
    });
    await ThemeController.instance.apply(theme);
  }
}
