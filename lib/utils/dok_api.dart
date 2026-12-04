import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class DoKApi {
  Future<Map<dynamic, dynamic>> getStatistics(
    String deckId,
    String apiKey,
  ) async {
    // var deckId = "698aa648-94e2-4a71-a6f7-96d8dbb38430";
    // var apiKey = "00868570-ba82-44e0-a6c5-40d37c438d19";

    var url = Uri.parse(
      "https://decksofkeyforge.com/public-api/v3/decks/$deckId",
    );

    var response = await http.get(url, headers: {"Api-Key": apiKey});
    final responseBody = utf8.decode(response.bodyBytes);

    if (kDebugMode) {
      debugPrint(
        'DoK API response: HTTP ${response.statusCode}, '
        'content-type: ${response.headers['content-type']}',
      );
      debugPrint(responseBody);
    }

    if (response.statusCode == 200) {
      return {
        "status": response.statusCode,
        "deck": deckParse(json.decode(responseBody)["deck"]),
      };
    } else {
      return {"status": response.statusCode};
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

  Future<Map<dynamic, dynamic>> importDoKDecks(String apiKey) async {
    int count = 0;
    List decks = [];
    http.Response response;
    List responseDecks;

    while (true) {
      var url = Uri.parse(
        "https://decksofkeyforge.com/public-api/v1/my-decks?page=$count",
      );

      response = await http.get(url, headers: {"Api-Key": apiKey});

      if (response.statusCode == 200) {
        responseDecks = json.decode(utf8.decode(response.bodyBytes));

        if (responseDecks.isEmpty) {
          break;
        }

        for (var deck in responseDecks) {
          decks.add(deckParse(deck["deck"]));
        }
      } else {
        //caso haja erro na solicitação
        return {"status": response.statusCode};
      }

      count++;
    }

    return {"status": response.statusCode, "decks": decks};
  }
}
