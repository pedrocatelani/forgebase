import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgebase/utils/badges.dart';
import 'package:forgebase/utils/tournaments.dart';

void main() {
  test('tier segue a colocação', () {
    expect(sealedTierForPlace(1), BadgeTier.darkAember);
    expect(sealedTierForPlace(2), BadgeTier.aember);
    expect(sealedTierForPlace(3), BadgeTier.aember);
    expect(sealedTierForPlace(4), BadgeTier.unforged);
    expect(sealedTierForPlace(12), BadgeTier.unforged);
  });

  test('SealedDeck.fromMap lê os campos e tolera ausência', () {
    final deck = SealedDeck.fromMap('abc', {
      'code': 'ABCDE',
      'name': 'Copa',
      'uid': 'u1',
      'place': 2,
      'wins': 2,
      'losses': 1,
      'players': 8,
      'date': Timestamp.fromDate(DateTime(2026, 12, 15)),
    });
    expect(deck.id, 'abc');
    expect(deck.tier, BadgeTier.aember);
    expect(deck.date, DateTime(2026, 12, 15));
    final empty = SealedDeck.fromMap('x', {});
    expect(empty.place, 0);
    expect(empty.date, isNull);
    expect(empty.tier, BadgeTier.unforged);
  });
}
