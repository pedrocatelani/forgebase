import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

enum DeckFetchStage { fetching, importing, saving }

class DoKApi {
  static const _importRetries = 2;
  static const _importRetryDelay = Duration(seconds: 2);

  Future<Map<dynamic, dynamic>> _fetchDeck(String deckId, String apiKey) async {
    final url = Uri.parse(
      "https://decksofkeyforge.com/public-api/v3/decks/$deckId",
    );

    final response = await http.get(url, headers: {"Api-Key": apiKey});
    final responseBody = utf8.decode(response.bodyBytes);

    if (kDebugMode) {
      debugPrint(
        'DoK API response: HTTP ${response.statusCode}, '
        'content-type: ${response.headers['content-type']}',
      );
      debugPrint(responseBody);
    }

    if (response.statusCode != 200) {
      return {"status": response.statusCode};
    }

    final deck = json.decode(responseBody)["deck"];
    if (deck is Map && deck["housesAndCards"] == null) {
      return {"status": 404};
    }

    return {"status": response.statusCode, "deck": deckParse(deck)};
  }

  Future<Map<dynamic, dynamic>> getStatistics(
    String deckId,
    String apiKey, {
    bool importIfMissing = false,
    void Function(DeckFetchStage stage)? onStage,
  }) async {
    onStage?.call(DeckFetchStage.fetching);
    var result = await _fetchDeck(deckId, apiKey);
    if (result["status"] != 404 || !importIfMissing) return result;

    onStage?.call(DeckFetchStage.importing);
    final importStatus = await importDeck(deckId);
    if (importStatus != 200) return {"status": importStatus};

    for (var attempt = 0; attempt < _importRetries; attempt++) {
      await Future.delayed(_importRetryDelay);
      result = await _fetchDeck(deckId, apiKey);
      if (result["status"] != 404) return result;
    }
    return {"status": 404};
  }

  Future<int> importDeck(String deckId) async {
    try {
      final url = Uri.parse(
        "https://decksofkeyforge.com/api/decks/$deckId/import",
      );
      final response = await http
          .post(url)
          .timeout(const Duration(seconds: 30));
      if (response.statusCode == 417) return 404;
      if (response.statusCode != 200) return response.statusCode;
      return utf8.decode(response.bodyBytes).trim() == 'true' ? 200 : 404;
    } catch (_) {
      return 0;
    }
  }

  static int _intOf(dynamic value) => value is num ? value.toInt() : 0;

  Map<dynamic, dynamic> deckParse(var deck) {
    if (deck is! Map) {
      throw const FormatException('Deck API response is not an object');
    }

    final housesAndCards = deck["housesAndCards"];
    if (housesAndCards is! List) {
      throw const FormatException(
        'Deck API response is missing a valid housesAndCards list',
      );
    }

    List houses = [];
    List houseNames = [];

    for (var house in housesAndCards) {
      houseNames.add(house["house"]);

      Map houseDict = {"name": house["house"], "cards": []};

      for (var card in house["cards"]) {
        houseDict["cards"].add({
          "title": card["cardTitle"],
          "url": card["cardTitleUrl"],
          "rarity": card["rarity"]?.toString() ?? '',
          "maverick": card["maverick"] == true,
          "anomaly": card["anomaly"] == true,
          "legacy": card["legacy"] == true,
          "enhanced": card["enhanced"] == true,
          "bonusAember": _intOf(card["bonusAember"]),
          "bonusCapture": _intOf(card["bonusCapture"]),
          "bonusDamage": _intOf(card["bonusDamage"]),
          "bonusDraw": _intOf(card["bonusDraw"]),
          "bonusDiscard": _intOf(card["bonusDiscard"]),
        });
      }

      houses.add(houseDict);
    }

    var parsed = {
      "vaulId": deck["keyforgeId"] ?? 0,
      "name": deck["name"],
      "expansion": deck["expansion"],
      "sas": deck["sasRating"] ?? 0,
      "aerc": deck["aercScore"] ?? 0,
      "synergy": deck["synergyRating"] ?? 0,
      "antiSynergy": deck["antisynergyRating"] ?? 0,
      "sasPercentile": deck["sasPercentile"] ?? 0,
      "creatureCount": deck["creatureCount"] ?? 0,
      "actionCount": deck["actionCount"] ?? 0,
      "artifactCount": deck["artifactCount"] ?? 0,
      "upgradeCount": deck["upgradeCount"] ?? 0,
      "expectedAember": deck["expectedAmber"] ?? 0,
      "aemberControl": deck["amberControl"] ?? 0,
      "creatureControl": deck["creatureControl"] ?? 0,
      "efficiency": deck["efficiency"] ?? 0,
      "recursion": deck["recursion"] ?? 0,
      "effectivePower": deck["effectivePower"] ?? 0,
      "creatureProtection": deck["creatureProtection"] ?? 0,
      "disruption": deck["disruption"] ?? 0,
      "other": deck["other"] ?? 0,
      "bonusAember": deck["rawAmber"] ?? 0,
      "totalPower": deck["totalPower"] ?? 0,
      "totalArmor": deck["totalArmor"] ?? 0,
      "archivesTargetted": deck["cardArchiveCount"] ?? 0,
      "archivesRandom": deck["cardDrawCount"] ?? 0,
      "keyCheatCount": deck["keyCheatCount"] ?? 0,
      "houses": houses,
      "housesNames": houseNames,
      "lastSasUpdate": deck["lastSasUpdate"] ?? 0,
    };

    return parsed;
  }

  Future<Map<dynamic, dynamic>> importDoKDecks(
    String apiKey, {
    void Function(int decksFetched)? onPage,
  }) async {
    int page = 0;
    final decks = [];

    try {
      while (true) {
        final url = Uri.parse(
          "https://decksofkeyforge.com/public-api/v1/my-decks?page=$page",
        );

        final response = await http
            .get(url, headers: {"Api-Key": apiKey})
            .timeout(const Duration(seconds: 30));

        if (response.statusCode != 200) {
          return {"status": response.statusCode};
        }

        final responseDecks = json.decode(utf8.decode(response.bodyBytes));
        if (responseDecks is! List) {
          return {"status": 0};
        }
        if (responseDecks.isEmpty) {
          break;
        }

        for (var item in responseDecks) {
          final deck = item is Map ? item["deck"] : null;
          if (deck is! Map) continue;
          final id = deck["keyforgeId"];
          if (id is! String || id.length != 36) continue;
          decks.add(deckParse(deck));
        }

        onPage?.call(decks.length);
        if (responseDecks.length < 100) break;
        page++;
      }
    } catch (_) {
      return {"status": 0};
    }

    return {"status": 200, "decks": decks};
  }
}
