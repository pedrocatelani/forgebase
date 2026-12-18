import 'package:forgebase/theme/forge_theme.dart';

const decksPerMilestone = 10;
const decksMilestoneReward = 10;
const playedReward = 5;
const organizedReward = 10;
const organizedMinPlayers = 4;
const podiumRewards = {1: 15, 2: 10, 3: 5};

int deckMilestones(int deckCount) =>
    deckCount <= 0 ? 0 : deckCount ~/ decksPerMilestone;

int podiumReward(int place) => podiumRewards[place] ?? 0;

int placeFromAwards(Map<String, int> awards, String uid) {
  final mine = awards[uid];
  if (mine == null || mine <= 0) return 0;
  final distinct =
      awards.values.where((v) => v > 0).toSet().toList()
        ..sort((a, b) => b.compareTo(a));
  final index = distinct.indexOf(mine);
  return index >= 0 && index < 3 ? index + 1 : 0;
}

bool countsAsOrganized(int totalPlayers) => totalPlayers >= organizedMinPlayers;

int earned(int deckCount, int played, List<int> podiums, int organized) {
  var total = deckMilestones(deckCount) * decksMilestoneReward;
  total += (played < 0 ? 0 : played) * playedReward;
  for (final place in podiums) {
    total += podiumReward(place);
  }
  total += (organized < 0 ? 0 : organized) * organizedReward;
  return total;
}

int spent(Iterable<HouseTheme> owned) {
  var total = 0;
  for (final theme in owned.toSet()) {
    total += theme.price;
  }
  return total;
}

int balance(int earnedTotal, int spentTotal) {
  final value = earnedTotal - spentTotal;
  return value < 0 ? 0 : value;
}

class StarAemberSummary {
  const StarAemberSummary({
    required this.deckCount,
    required this.played,
    required this.podiums,
    required this.organized,
    required this.owned,
  });

  final int deckCount;
  final int played;
  final List<int> podiums;
  final int organized;
  final List<HouseTheme> owned;

  int get fromDecks => deckMilestones(deckCount) * decksMilestoneReward;
  int get fromPlayed => played * playedReward;
  int get fromPodiums => podiums.fold(0, (sum, p) => sum + podiumReward(p));
  int get fromOrganized => organized * organizedReward;
  int get totalEarned => earned(deckCount, played, podiums, organized);
  int get totalSpent => spent(owned);
  int get available => balance(totalEarned, totalSpent);
  int get decksIntoMilestone => deckCount % decksPerMilestone;
  int get decksToNextMilestone => decksPerMilestone - decksIntoMilestone;

  bool canAfford(HouseTheme theme) => available >= theme.price;
  bool owns(HouseTheme theme) => theme.isFree || owned.contains(theme);
}
