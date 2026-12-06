import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:forgebase/utils/dok_api.dart';
import 'package:forgebase/utils/language.dart';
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

    final batch = _db.batch();
    var changes = 0;
    for (final doc in docs) {
      if (doc.data()['owner_name'] != name) {
        batch.update(doc.reference, {'owner_name': name});
        changes++;
      }
    }
    if (changes > 0) await batch.commit();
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
