import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:forgebase/theme/forge_theme.dart';
import 'package:forgebase/utils/badges.dart';
import 'package:forgebase/utils/dok_api.dart';
import 'package:forgebase/utils/language.dart';
import 'package:forgebase/utils/search_text.dart';
import 'package:forgebase/utils/tournaments.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:image_picker/image_picker.dart';

class FirebaseColletion {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final dokApi = DoKApi();

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> insertUser(String email, var data) async {
    await _db.collection('users').doc(email).set(data);
  }

  Future<bool> userDocumentExists(String userEmail) async {
    final doc = await _db.collection('users').doc(userEmail).get();
    return doc.exists;
  }

  Future<String> getApiKey(String userEmail) async {
    DocumentSnapshot doc = await _db.collection('users').doc(userEmail).get();
    return doc['api_key'];
  }

  Future<String> getUserLanguage(String userEmail) async {
    final doc = await _db.collection('users').doc(userEmail).get();
    final data = doc.data();
    return normalizeLanguageCode(data?['language']?.toString());
  }

  Future<void> updateUserLanguage(String userEmail, String language) async {
    await _db.collection('users').doc(userEmail).update({
      'language': normalizeLanguageCode(language),
    });
  }

  Future<bool> isAdmin(String userEmail) async {
    final doc = await _db.collection('users').doc(userEmail).get();
    return doc.data()?['is_admin'] == true;
  }

  Future<void> sendFeedback({
    required String userEmail,
    required String userName,
    required String category,
    required String message,
    required String language,
  }) async {
    await _db.collection('feedbacks').add({
      'user_email': userEmail,
      'user_name':
          userName.length > 100 ? userName.substring(0, 100) : userName,
      'category': category,
      'message': message.trim(),
      'language': normalizeLanguageCode(language),
      'status': 'new',
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  Query<Map<String, dynamic>> _feedbacksQuery(String? status) {
    Query<Map<String, dynamic>> query = _db.collection('feedbacks');
    if (status != null) query = query.where('status', isEqualTo: status);
    return query;
  }

  Future<QuerySnapshot<Map<String, dynamic>>> getFeedbacks({
    String? status,
    DocumentSnapshot? startAfter,
    int limit = 20,
  }) {
    var query = _feedbacksQuery(
      status,
    ).orderBy('created_at', descending: true).limit(limit);
    if (startAfter != null) query = query.startAfterDocument(startAfter);
    return query.get();
  }

  Future<int> countFeedbacks({String? status}) async {
    final snapshot = await _feedbacksQuery(status).count().get();
    return snapshot.count ?? 0;
  }

  Future<Map<String, dynamic>?> getFeedback(String id) async {
    final doc = await _db.collection('feedbacks').doc(id).get();
    return doc.data();
  }

  Future<void> setFeedbackStatus(String id, String status) async {
    await _db.collection('feedbacks').doc(id).update({'status': status});
  }

  Future<void> insertDeck(
    String userEmail,
    String deckId,
    Map<String, dynamic> deckData,
  ) async {
    deckData['user_email'] = userEmail;
    deckData['owner_name'] =
        FirebaseAuth.instance.currentUser?.displayName ?? '';
    deckData['owner_uid'] = FirebaseAuth.instance.currentUser?.uid ?? '';

    await _db.collection('decks').doc(deckId).set(deckData);
  }

  Future<void> uploadUserImage(String userEmail, BuildContext context) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      const maxSizeInBytes = 1048576;

      if (bytes.length < maxSizeInBytes) {
        final base64Image = base64Encode(bytes);

        // ignore: unnecessary_null_comparison
        if (userEmail != null) {
          await _db.collection('users').doc(userEmail).update({
            'user_image': base64Image,
          });
          try {
            await syncProfile();
          } catch (_) {}
        }
      } else {
        _showSnackBar(context, translate('FIREBASE.IMAGE_TOO_LARGE'));
      }
    }
  }

  Future<Uint8List?> getUserImage(String userEmail) async {
    if (userEmail.isEmpty) return null;
    final doc = await _db.collection('users').doc(userEmail).get();
    final base64Image = doc.data()?['user_image'];
    if (base64Image is! String || base64Image.isEmpty) return null;
    try {
      final bytes = base64Decode(base64Image);
      return bytes.isEmpty ? null : bytes;
    } on FormatException {
      return null;
    }
  }

  Future<void> unlinkDecksUser(String userEmail) async {
    final decksReference = _db.collection('decks');
    final querySnapshot =
        await decksReference.where('user_email', isEqualTo: userEmail).get();
    for (final doc in querySnapshot.docs) {
      await decksReference.doc(doc.id).update({
        'user_email': '',
        'owner_name': '',
        'owner_uid': '',
      });
    }
  }

  Future<void> syncOwnerName(
    String userEmail,
    String name, {
    List<QueryDocumentSnapshot<Map<String, dynamic>>>? docs,
  }) async {
    docs ??=
        (await _db
                .collection('decks')
                .where('user_email', isEqualTo: userEmail)
                .get())
            .docs;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    final changes =
        <DocumentReference<Map<String, dynamic>>, Map<String, Object>>{};
    for (final doc in docs) {
      final data = doc.data();
      final update = <String, Object>{};
      if (data['owner_name'] != name) update['owner_name'] = name;
      if (uid != null && data['owner_uid'] != uid) update['owner_uid'] = uid;
      if (update.isNotEmpty) changes[doc.reference] = update;
    }

    final entries = changes.entries.toList();
    for (var i = 0; i < entries.length; i += 400) {
      final batch = _db.batch();
      for (final entry in entries.skip(i).take(400)) {
        batch.update(entry.key, entry.value);
      }
      await batch.commit();
    }
  }

  Future<String> _buildThumb(Uint8List? bytes) async {
    if (bytes == null || bytes.isEmpty) return '';
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      codec.dispose();
      final source = frame.image;
      final side = min(source.width, source.height).toDouble();
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawImageRect(
        source,
        Rect.fromLTWH(
          (source.width - side) / 2,
          (source.height - side) / 2,
          side,
          side,
        ),
        const Rect.fromLTWH(0, 0, 128, 128),
        Paint()..filterQuality = FilterQuality.medium,
      );
      source.dispose();
      final picture = recorder.endRecording();
      final thumb = await picture.toImage(128, 128);
      picture.dispose();
      final data = await thumb.toByteData(format: ui.ImageByteFormat.png);
      thumb.dispose();
      if (data == null) return '';
      final encoded = base64Encode(data.buffer.asUint8List());
      return encoded.length > 90000 ? '' : encoded;
    } catch (_) {
      return '';
    }
  }

  Future<void> syncProfile({
    String? name,
    List<QueryDocumentSnapshot<Map<String, dynamic>>>? docs,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email;
    if (user == null || email == null) return;

    docs ??=
        (await _db
            .collection('decks')
            .where('user_email', isEqualTo: email)
            .get(const GetOptions(source: Source.server))).docs;

    final profileName = (name ?? user.displayName ?? '').trim();
    final stats = BadgeStats.fromDecks(docs.map((doc) => doc.data()));
    var tournamentPoints = 0;
    try {
      tournamentPoints = await TournamentService().pointsOf(user.uid);
    } catch (_) {
      tournamentPoints = -1;
    }
    final nameSearch = searchPrefixes(profileName);
    final data = <String, dynamic>{
      'name':
          profileName.length > 100
              ? profileName.substring(0, 100)
              : profileName,
      'name_search': nameSearch,
      'thumb': await _buildThumb(await getUserImage(email)),
      'deck_count': stats.deckCount,
      'sas_top5': stats.sasTop5,
    };
    if (tournamentPoints >= 0) data['tournament_points'] = tournamentPoints;

    final reference = _db.collection('profiles').doc(user.uid);
    final existing = (await reference.get()).data();
    if (existing != null) {
      final changed =
          existing['name'] != data['name'] ||
          !listEquals(
            List<String>.from(existing['name_search'] ?? const []),
            nameSearch,
          ) ||
          existing['thumb'] != data['thumb'] ||
          existing['deck_count'] != data['deck_count'] ||
          existing['sas_top5'] != data['sas_top5'] ||
          (tournamentPoints >= 0 &&
              existing['tournament_points'] != tournamentPoints);
      if (!changed) return;
    } else {
      data['featured_badge'] = '';
    }

    data['updated_at'] = FieldValue.serverTimestamp();
    await reference.set(data, SetOptions(merge: true));
  }

  Future<void> setFeaturedBadge(String badgeId) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final reference = _db.collection('profiles').doc(uid);
    if (!(await reference.get()).exists) await syncProfile();
    await reference.update({
      'featured_badge': badgeId,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteProfile() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    await _db.collection('profiles').doc(uid).delete();
  }

  Stream<PublicProfile?> profileStream(String uid) {
    return _db.collection('profiles').doc(uid).snapshots().map((snapshot) {
      final data = snapshot.data();
      return data == null ? null : PublicProfile.fromMap(uid, data);
    });
  }

  Future<PublicProfile?> getProfile(String uid) async {
    final snapshot = await _db.collection('profiles').doc(uid).get();
    final data = snapshot.data();
    return data == null ? null : PublicProfile.fromMap(uid, data);
  }

  Future<List<PublicProfile>> searchProfiles(String term) async {
    final normalized = normalizeSearch(term);
    if (normalized.isEmpty) return [];
    final snapshot =
        await _db
            .collection('profiles')
            .where(
              'name_search',
              arrayContains: truncateRunes(normalized, maxPrefixLength),
            )
            .limit(20)
            .get();
    return [
      for (final doc in snapshot.docs)
        PublicProfile.fromMap(doc.id, doc.data()),
    ].where((profile) => matchesSearch(profile.name, normalized)).toList();
  }

  Future<bool> rebuildDeck(
    String deckId,
    String userEmail,
    BuildContext context,
  ) async {
    try {
      final apiKey = await getApiKey(userEmail);
      final result = await dokApi.getStatistics(
        deckId,
        apiKey,
        importIfMissing: true,
      );
      if (result['status'] == 200) {
        await insertDeck(
          userEmail,
          deckId,
          Map<String, dynamic>.from(result['deck']),
        );
        if (context.mounted) {
          _showSnackBar(context, translate('FIREBASE.DECK_REBUILT'));
        }
        return true;
      }
      if (context.mounted) {
        _showSnackBar(
          context,
          translate(
            'FIREBASE.DECK_REBUILD_ERROR',
            namedArgs: {'status': result['status'].toString()},
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        _showSnackBar(
          context,
          translate(
            'FIREBASE.DECK_REBUILD_ERROR',
            namedArgs: {'status': e.toString()},
          ),
        );
      }
    }
    return false;
  }

  Future<void> deleteUserDocument(String userEmail) async {
    await _db.collection('users').doc(userEmail).delete();
  }

  Future<bool> updateApiKey(String userEmail, String apiKey) async {
    String dokiD = 'c340a4e0-eec2-4b80-b333-178b65b6f596';
    final result = await dokApi.getStatistics(dokiD, apiKey);
    if (result['status'] == 200) {
      await _db.collection('users').doc(userEmail).update({
        'api_key': apiKey.trim(),
      });
      return true;
    }
    return false;
  }

  Future<bool> saveDeck(
    String dokiD,
    String userEmail,
    BuildContext context, {
    void Function(DeckFetchStage stage)? onStage,
  }) async {
    final apiKey = await getApiKey(userEmail);

    final checkDeckRegistered =
        await _db.collection('decks').where('vaulId', isEqualTo: dokiD).get();
    // ignore: unnecessary_null_comparison
    if (checkDeckRegistered.docs.isEmpty) {
      final result = await dokApi.getStatistics(
        dokiD,
        apiKey,
        importIfMissing: true,
        onStage: onStage,
      );
      if (!context.mounted) return false;
      if (result['status'] == 200) {
        onStage?.call(DeckFetchStage.saving);
        await insertDeck(
          userEmail,
          dokiD,
          Map<String, dynamic>.from(result['deck']),
        );
        if (!context.mounted) return true;
        _showSnackBar(context, translate('FIREBASE.DECK_SAVED'));
        return true;
      } else if (result['status'] == 404) {
        _showSnackBar(context, translate('MASTER_VAULT.DECK_NOT_ON_DOK'));
        return false;
      } else {
        _showSnackBar(
          context,
          translate(
            'FIREBASE.DECK_FIND_ERROR',
            namedArgs: {'status': result['status'].toString()},
          ),
        );
        return false;
      }
    } else {
      for (var doc in checkDeckRegistered.docs) {
        if (doc['user_email'] == '') {
          await _db.collection('decks').doc(dokiD).update({
            'user_email': userEmail,
            'owner_name': FirebaseAuth.instance.currentUser?.displayName ?? '',
            'owner_uid': FirebaseAuth.instance.currentUser?.uid ?? '',
          });
          if (!context.mounted) return true;
          _showSnackBar(context, translate('FIREBASE.ABANDONED_DECK_FOUND'));
          return true;
        } else {
          if (!context.mounted) return false;
          _showSnackBar(context, translate('FIREBASE.DECK_ALREADY_REGISTERED'));
          return false;
        }
      }
    }
    return false;
  }

  static const _syncedFields = [
    'name',
    'lastSasUpdate',
    'sas',
    'aerc',
    'synergy',
    'antiSynergy',
    'sasPercentile',
    'expectedAember',
    'aemberControl',
    'creatureControl',
    'efficiency',
    'recursion',
    'effectivePower',
    'creatureProtection',
    'disruption',
    'other',
  ];

  bool _needsUpdate(Map<String, dynamic> onDb, Map fresh) {
    for (final field in _syncedFields) {
      if (onDb[field] != fresh[field]) return true;
    }
    if (onDb['owner_name'] == null) return true;

    final houses = onDb['houses'];
    if (houses is List) {
      for (final house in houses) {
        final cards = house is Map ? house['cards'] : null;
        if (cards is! List) continue;
        for (final card in cards) {
          if (card is Map && !card.containsKey('rarity')) return true;
        }
      }
    }
    return false;
  }

  Future<DeckSyncResult> syncDoK(
    String userEmail, {
    void Function(int done, int total)? onProgress,
    void Function(int decksFetched)? onFetch,
  }) async {
    final result = DeckSyncResult();

    final Map imported;
    try {
      final apiKey = await getApiKey(userEmail);
      imported = await dokApi.importDoKDecks(apiKey, onPage: onFetch);
    } catch (_) {
      result.status = 0;
      return result;
    }

    if (imported['status'] != 200) {
      result.status = imported['status'] as int;
      return result;
    }

    final decks = List<Map>.from(imported['decks']);
    final total = decks.length;
    var done = 0;

    Future<void> process(Map deck) async {
      try {
        final id = deck['vaulId'] as String;
        final snapshot = await _db.collection('decks').doc(id).get();
        final data = Map<String, dynamic>.from(deck);

        if (!snapshot.exists) {
          result.pending.add(deck);
        } else {
          final onDb = snapshot.data() ?? {};
          final owner = onDb['user_email'];
          if (owner == '') {
            result.pending.add({...deck, 'abandoned': true});
          } else if (owner != userEmail) {
            result.ownedByOthers.add(deck['name'].toString());
          } else if (_needsUpdate(onDb, deck)) {
            await insertDeck(userEmail, id, data);
            result.updated++;
          } else {
            result.unchanged++;
          }
        }
      } catch (_) {
        result.failed++;
      }
      done++;
      onProgress?.call(done, total);
    }

    onProgress?.call(0, total);
    for (var i = 0; i < total; i += 10) {
      await Future.wait(decks.skip(i).take(10).map(process));
    }

    return result;
  }

  Future<DeckImportResult> importSelectedDecks(
    String userEmail,
    List<Map> decks, {
    void Function(int done, int total)? onProgress,
  }) async {
    final result = DeckImportResult();
    final total = decks.length;
    var done = 0;

    Future<void> process(Map deck) async {
      try {
        final id = deck['vaulId'] as String;
        final data = Map<String, dynamic>.from(deck)..remove('abandoned');
        final snapshot = await _db.collection('decks').doc(id).get();

        if (!snapshot.exists) {
          await insertDeck(userEmail, id, data);
          result.added++;
        } else {
          final owner = snapshot.data()?['user_email'];
          if (owner == '') {
            await insertDeck(userEmail, id, data);
            result.claimed++;
          } else if (owner != userEmail) {
            result.ownedByOthers++;
          } else {
            result.unchanged++;
          }
        }
      } catch (_) {
        result.failed++;
      }
      done++;
      onProgress?.call(done, total);
    }

    onProgress?.call(0, total);
    for (var i = 0; i < total; i += 10) {
      await Future.wait(decks.skip(i).take(10).map(process));
    }

    return result;
  }
}

class PublicProfile {
  PublicProfile({
    required this.uid,
    required this.name,
    required this.thumb,
    required this.featuredId,
    required this.deckCount,
    required this.sasTop5,
    this.tournamentPoints = 0,
    this.theme = HouseTheme.padrao,
  });

  factory PublicProfile.fromMap(String uid, Map<String, dynamic> data) {
    Uint8List? thumb;
    final encoded = data['thumb'];
    if (encoded is String && encoded.isNotEmpty) {
      try {
        thumb = base64Decode(encoded);
      } on FormatException {
        thumb = null;
      }
    }
    int number(Object? value) => value is num ? value.toInt() : 0;
    return PublicProfile(
      uid: uid,
      name: '${data['name'] ?? ''}',
      thumb: thumb,
      featuredId: '${data['featured_badge'] ?? ''}',
      deckCount: number(data['deck_count']),
      sasTop5: number(data['sas_top5']),
      tournamentPoints: number(data['tournament_points']),
      theme: HouseTheme.fromId(data['theme']),
    );
  }

  final String uid;
  final String name;
  final Uint8List? thumb;
  final String featuredId;
  final int deckCount;
  final int sasTop5;
  final int tournamentPoints;
  final HouseTheme theme;

  BadgeStats get stats => BadgeStats(
    deckCount: deckCount,
    sasTop5: sasTop5,
    tournamentPoints: tournamentPoints,
  );
}

class DeckSyncResult {
  int status = 200;
  int updated = 0;
  int unchanged = 0;
  int failed = 0;
  final List<String> ownedByOthers = [];
  final List<Map> pending = [];

  int get total =>
      updated + unchanged + failed + ownedByOthers.length + pending.length;
}

class DeckImportResult {
  int added = 0;
  int claimed = 0;
  int unchanged = 0;
  int failed = 0;
  int ownedByOthers = 0;

  int get imported => added + claimed;
}
