import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:forgebase/utils/translate.dart';

enum StatCategory {
  aember(Color(0xFFFFC23D), 'DECK.CATEGORY.AEMBER'),
  creature(Color(0xFFF0603A), 'DECK.CATEGORY.CREATURE'),
  speed(Color(0xFF4FB0F0), 'DECK.CATEGORY.SPEED'),
  extras(Color(0xFF7BD66A), 'DECK.CATEGORY.EXTRAS'),
  cards(Color(0xFFD76BE8), 'DECK.CATEGORY.CARDS'),
  score(Color(0xFFB692F6), 'DECK.CATEGORY.SCORE');

  const StatCategory(this.color, this.labelKey);
  final Color color;
  final String labelKey;
}

enum StatTrait {
  expectedAember('aember_expected', StatCategory.aember, 'EXPECTED_AEMBER', 30),
  aemberControl('aember_control', StatCategory.aember, 'AEMBER_CONTROL', 15),
  bonusAember('aember_bonus', StatCategory.aember, 'BONUS_AEMBER'),
  creatureControl(
    'creature_control',
    StatCategory.creature,
    'CREATURE_CONTROL',
    20,
  ),
  effectivePower(
    'effective_power',
    StatCategory.creature,
    'EFFECTIVE_POWER',
    100,
  ),
  creatureProtection(
    'creature_protection',
    StatCategory.creature,
    'CREATURE_PROTECTION',
  ),
  efficiency('efficiency', StatCategory.speed, 'EFFICIENCY', 15),
  disruption('disruption', StatCategory.speed, 'DISRUPTION', 8),
  recursion('recursion', StatCategory.speed, 'RECURSION'),
  other('other', StatCategory.extras, 'OTHER'),
  creatureCount('creature_count', StatCategory.cards, 'CREATURE_COUNT'),
  actionCount('action_count', StatCategory.cards, 'ACTION_COUNT'),
  artifactCount('artifact_count', StatCategory.cards, 'ARTIFACT_COUNT'),
  upgradeCount('upgrade_count', StatCategory.cards, 'UPGRADE_COUNT'),
  sas('sas', StatCategory.score, 'SAS'),
  aerc('aerc', StatCategory.score, 'AERC'),
  synergy('synergy', StatCategory.score, 'SYNERGY'),
  antiSynergy('anti_synergy', StatCategory.score, 'ANTI_SYNERGY'),
  sasPercentile('percentile', StatCategory.score, 'SAS_PERCENTILE');

  const StatTrait(this.file, this.category, this._key, [this.radarMax]);
  final String file;
  final StatCategory category;
  final String _key;
  final num? radarMax;

  String get field => name;
  String get labelKey => 'DECK.TRAIT.$_key';
  String get shortLabelKey => 'DECK.TRAIT_SHORT.$_key';
}

class StatIcon extends StatelessWidget {
  const StatIcon(this.trait, {super.key, this.size = 24});
  final StatTrait trait;
  final double size;

  @override
  Widget build(BuildContext context) {
    final folder = size < 24 ? 'flat' : 'medal';
    return SvgPicture.asset(
      'assets/icons/stats/$folder/${trait.file}.svg',
      width: size,
      height: size,
      semanticsLabel: translate(trait.labelKey),
    );
  }
}

enum CardBonus {
  aember('bonusAember', 'aember_bonus', 'AEMBER'),
  capture('bonusCapture', 'bonus_capture', 'CAPTURE'),
  damage('bonusDamage', 'bonus_damage', 'DAMAGE'),
  draw('bonusDraw', 'bonus_draw', 'DRAW'),
  discard('bonusDiscard', 'bonus_discard', 'DISCARD');

  const CardBonus(this.field, this.file, this._key);
  final String field;
  final String file;
  final String _key;

  String get labelKey => 'DECK.BONUS.$_key';
}

class BonusIcon extends StatelessWidget {
  const BonusIcon(this.bonus, {super.key, this.size = 16});
  final CardBonus bonus;
  final double size;

  @override
  Widget build(BuildContext context) {
    final folder = size < 24 ? 'flat' : 'medal';
    return SvgPicture.asset(
      'assets/icons/stats/$folder/${bonus.file}.svg',
      width: size,
      height: size,
      semanticsLabel: translate(bonus.labelKey),
    );
  }
}
