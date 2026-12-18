import 'package:flutter_test/flutter_test.dart';
import 'package:forgebase/theme/forge_theme.dart';
import 'package:forgebase/utils/star_aember.dart';

void main() {
  group('earned', () {
    test('sem atividade não rende nada', () {
      expect(earned(0, 0, const [], 0), 0);
    });

    test('+10 a cada 10 decks', () {
      expect(earned(9, 0, const [], 0), 0);
      expect(earned(10, 0, const [], 0), 10);
      expect(earned(25, 0, const [], 0), 20);
    });

    test('+5 por torneio jogado', () {
      expect(earned(0, 3, const [], 0), 15);
    });

    test('pódio 15/10/5', () {
      expect(earned(0, 0, const [1], 0), 15);
      expect(earned(0, 0, const [2], 0), 10);
      expect(earned(0, 0, const [3], 0), 5);
      expect(earned(0, 0, const [1, 2, 3, 3], 0), 35);
    });

    test('+10 por torneio organizado', () {
      expect(earned(0, 0, const [], 2), 20);
    });

    test('retroativo: soma todos os marcos atuais', () {
      expect(earned(23, 4, const [1, 3], 1), 20 + 20 + 20 + 10);
    });
  });

  group('placeFromAwards', () {
    test('o maior valor é o 1º, depois 2º e 3º', () {
      const awards = {'a': 12, 'b': 8, 'c': 4};
      expect(placeFromAwards(awards, 'a'), 1);
      expect(placeFromAwards(awards, 'b'), 2);
      expect(placeFromAwards(awards, 'c'), 3);
    });

    test('funciona com as faixas de 6/4/2 e 18/12/6', () {
      expect(placeFromAwards(const {'a': 6, 'b': 4, 'c': 2}, 'b'), 2);
      expect(placeFromAwards(const {'a': 18, 'b': 12, 'c': 6}, 'c'), 3);
    });

    test('quem não está no mapa não tem pódio', () {
      expect(placeFromAwards(const {'a': 6}, 'x'), 0);
      expect(placeFromAwards(const {}, 'x'), 0);
    });
  });

  group('organizado', () {
    test('exige 4 ou mais jogadores', () {
      expect(countsAsOrganized(3), isFalse);
      expect(countsAsOrganized(4), isTrue);
    });
  });

  group('gasto e saldo', () {
    test('preços: Geistoid 30, demais 40, total 270', () {
      expect(spent(const [HouseTheme.geistoid]), 30);
      expect(spent(const [HouseTheme.untamed]), 40);
      expect(
        spent(HouseTheme.values.where((t) => t != HouseTheme.padrao)),
        270,
      );
    });

    test('Padrão é grátis e duplicatas não contam duas vezes', () {
      expect(spent(const [HouseTheme.padrao]), 0);
      expect(spent(const [HouseTheme.geistoid, HouseTheme.geistoid]), 30);
    });

    test('saldo nunca fica negativo', () {
      expect(balance(10, 40), 0);
      expect(balance(50, 40), 10);
    });
  });

  group('StarAemberSummary', () {
    test('totais e progresso até o próximo marco de decks', () {
      const summary = StarAemberSummary(
        deckCount: 23,
        played: 4,
        podiums: [1, 3],
        organized: 1,
        owned: [HouseTheme.geistoid],
      );
      expect(summary.fromDecks, 20);
      expect(summary.fromPlayed, 20);
      expect(summary.fromPodiums, 20);
      expect(summary.fromOrganized, 10);
      expect(summary.totalEarned, 70);
      expect(summary.totalSpent, 30);
      expect(summary.available, 40);
      expect(summary.decksIntoMilestone, 3);
      expect(summary.decksToNextMilestone, 7);
      expect(summary.canAfford(HouseTheme.untamed), isTrue);
      expect(summary.owns(HouseTheme.geistoid), isTrue);
      expect(summary.owns(HouseTheme.padrao), isTrue);
      expect(summary.owns(HouseTheme.untamed), isFalse);
    });

    test('perdeu decks: temas ficam e o saldo mostra 0', () {
      const summary = StarAemberSummary(
        deckCount: 0,
        played: 0,
        podiums: [],
        organized: 0,
        owned: [HouseTheme.geistoid, HouseTheme.sanctum],
      );
      expect(summary.available, 0);
      expect(summary.owns(HouseTheme.sanctum), isTrue);
    });
  });
}
