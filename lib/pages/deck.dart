import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:forgebase/components/badge_icon.dart';
import 'package:forgebase/components/card_image_dialog.dart';
import 'package:forgebase/components/crystal_nav_bar.dart';
import 'package:forgebase/components/house_avatar.dart';
import 'package:forgebase/components/profile_header.dart';
import 'package:forgebase/components/sealed_deck_widgets.dart';
import 'package:forgebase/components/stat_icon.dart';
import 'package:forgebase/components/tournament_widgets.dart';
import 'package:forgebase/utils/_firebase_collections.dart';
import 'package:forgebase/utils/_get_info.dart';
import 'package:forgebase/utils/badges.dart';
import 'package:forgebase/utils/deck_format.dart';
import 'package:forgebase/utils/navigation.dart';
import 'package:forgebase/utils/tournaments.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

class DeckPage extends StatefulWidget {
  const DeckPage({super.key});

  @override
  State<DeckPage> createState() => _DeckPageState();
}

class _DeckPageState extends State<DeckPage> {
  Map<String, dynamic>? deckInfo;
  String _deckId = '';
  bool _rebuilding = false;
  SealedDeck? _sealed;
  final GlobalKey _sealedKey = GlobalKey();

  bool get _isOwner {
    final email = FirebaseAuth.instance.currentUser?.email;
    return email != null && deckInfo?['user_email'] == email;
  }

  Future<void> fetchDeckInfo(String deckId) async {
    final getinfo = GetInfo();

    final result = await getinfo.getDeckStatistics(deckId);
    if (!mounted) return;
    setState(() {
      deckInfo = result;
    });
  }

  Future<void> _loadSealed() async {
    try {
      final sealed = await TournamentService().sealedDeck(_deckId);
      if (mounted) setState(() => _sealed = sealed);
    } catch (_) {}
  }

  Future<void> _rebuild() async {
    if (_rebuilding) return;
    final email = FirebaseAuth.instance.currentUser?.email;
    if (email == null) return;
    setState(() => _rebuilding = true);
    final ok = await FirebaseColletion().rebuildDeck(_deckId, email, context);
    if (ok) await fetchDeckInfo(_deckId);
    if (mounted) setState(() => _rebuilding = false);
  }

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration.zero, () {
      final args =
          ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
      _deckId = args['id'];
      fetchDeckInfo(_deckId);
      _loadSealed();
    });
  }

  @override
  Widget build(BuildContext context) {
    NavTab selectedTab = NavTab.user;

    void onTapChange(int index) {
      setState(() {
        selectedTab = NavTab.values[index];
      });

      Navigator.pushNamedAndRemoveUntil(
        context,
        '/${NavTab.values[index].name}',
        (route) => false,
      );
    }

    if (deckInfo == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final deck = deckInfo!;

    return Scaffold(
      extendBody: true,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2B1F4A), Color(0xFF1C1B22), Color(0xFF1C1B22)],
            stops: [0, 0.22, 1],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 140),
            children: [
              _header(deck),
              const SizedBox(height: 16),
              _sasEquation(deck),
              if (_sealed != null) ...[
                const SizedBox(height: 28),
                _sealedSection(_sealed!),
              ],
              const SizedBox(height: 28),
              _sectionTitle('DECK.PROFILE'),
              const SizedBox(height: 12),
              _radar(deck),
              const SizedBox(height: 28),
              _sectionTitle('DECK.HOUSES'),
              const SizedBox(height: 12),
              if (_isOwner && _lacksCardData(deck)) _rebuildHint(),
              _houses(deck),
              const SizedBox(height: 4),
              _counts(deck),
              const SizedBox(height: 28),
              _sectionTitle('DECK.ALL_TRAITS'),
              const SizedBox(height: 12),
              _allTraits(deck),
              const SizedBox(height: 20),
              _openOnDok(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: ForgebaseCrystalNavigationBar(
        currentIndex: NavTab.values.indexOf(selectedTab),
        onTap: onTapChange,
      ),
    );
  }

  Future<void> _launchDok() async {
    var opened = false;
    try {
      opened = await launchUrl(
        Uri.parse('https://decksofkeyforge.com/decks/$_deckId'),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {}
    if (!opened && mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text(translate('DECK.OPEN_ON_DOK_ERROR'))),
        );
    }
  }

  Widget _openOnDok() {
    const accent = Color(0xFFB692F6);
    return Column(
      children: [
        ElevatedButton(
          onPressed: _launchDok,
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(double.infinity, 56),
            backgroundColor: const Color(0xFF39364B),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: accent, width: 1.5),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 10,
            children: [
              const Icon(Icons.open_in_new, color: accent),
              Flexible(
                child: Text(
                  translate('DECK.OPEN_ON_DOK'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          translate('DECK.OPEN_ON_DOK_HINT'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, color: DeckColors.textMuted),
        ),
      ],
    );
  }

  Widget _sectionTitle(String key) {
    return Text(
      translate(key),
      style: GoogleFonts.cinzel(fontSize: 16, color: DeckColors.textTitle),
    );
  }

  Widget _header(Map<String, dynamic> deck) {
    final ownerEmail = deck['user_email'];
    final ownerName = '${deck['owner_name'] ?? ''}'.trim();
    final ownerText =
        ownerEmail == ''
            ? translate('DECK.OWNER_NONE')
            : ownerName.isEmpty
            ? translate('DECK.OWNER_UNKNOWN')
            : ownerName;
    final ownerUid =
        ownerEmail == null || ownerEmail == ''
            ? ''
            : _isOwner
            ? FirebaseAuth.instance.currentUser?.uid ?? ''
            : '${deck['owner_uid'] ?? ''}';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Expanded(
                    child: Text(
                      '${deck['name'] ?? ''}',
                      style: GoogleFonts.cinzel(
                        fontSize: 17,
                        color: DeckColors.textTitle,
                      ),
                    ),
                  ),
                  if (_sealed != null) _sealedIcon(_sealed!),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                formatExpansion('${deck['expansion'] ?? ''}'),
                style: const TextStyle(
                  fontSize: 12,
                  color: DeckColors.textMuted,
                ),
              ),
              const SizedBox(height: 4),
              if (ownerUid.isNotEmpty)
                _ownerButton(ownerUid, ownerName)
              else
                Row(
                  children: [
                    const Icon(
                      Icons.person_outline,
                      size: 14,
                      color: DeckColors.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        ownerText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: DeckColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        if (_isOwner) ...[const SizedBox(width: 8), _rebuildButton()],
      ],
    );
  }

  String _sealedRole(BadgeTier tier) => translate(switch (tier) {
    BadgeTier.darkAember => 'DECK.SEALED_CHAMPION',
    BadgeTier.aember => 'DECK.SEALED_PODIUM',
    _ => 'DECK.SEALED_PLAYED',
  });

  Widget _sealedIcon(SealedDeck sealed) {
    final tier = sealed.tier;
    final label = translate(switch (tier) {
      BadgeTier.darkAember => 'DECK.SEALED_ICON_CHAMPION',
      BadgeTier.aember => 'DECK.SEALED_ICON_PODIUM',
      _ => 'DECK.SEALED_ICON_PLAYED',
    });
    void scroll() {
      final target = _sealedKey.currentContext;
      if (target == null) return;
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }

    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: scroll,
        child: Material(
          color: sealedTierBackground(tier),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: sealedTierBorder(tier), width: 2),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: scroll,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: BadgeIcon(
                badge: ForgeBadge.tournament,
                tier: tier,
                width: 40,
                decorative: true,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sealedSection(SealedDeck sealed) {
    final tier = sealed.tier;
    final info = translate(
      'DECK.SEALED_INFO',
      namedArgs: {
        'date':
            sealed.date == null ? '' : formatShortDate(context, sealed.date!),
        'players': '${sealed.players}',
        'wins': '${sealed.wins}',
        'losses': '${sealed.losses}',
      },
    );
    return Column(
      key: _sealedKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Row(
          children: [
            Expanded(child: _sectionTitle('DECK.SEALED_TITLE')),
            Text(
              _sealedRole(tier),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: sealedTierText(tier),
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: sealedTierBackground(tier),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: sealedTierBorder(tier), width: 2),
          ),
          child: Row(
            spacing: 12,
            children: [
              BadgeIcon(
                badge: ForgeBadge.tournament,
                tier: tier,
                width: 34,
                decorative: true,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      sealed.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      info,
                      style: const TextStyle(
                        fontSize: 12,
                        color: DeckColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Semantics(
                label: sealedPlaceLabel(sealed.place),
                child: ExcludeSemantics(
                  child: Text(
                    sealedPlaceLabel(sealed.place),
                    style: GoogleFonts.cinzel(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: sealedTierText(tier),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _ownerButton(String ownerUid, String ownerName) {
    final name =
        ownerName.isEmpty ? translate('DECK.OWNER_UNKNOWN') : ownerName;
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        button: true,
        label: translate('PLAYER.VIEW_PROFILE', namedArgs: {'name': name}),
        excludeSemantics: true,
        onTap: () => openPlayer(context, ownerUid),
        child: Material(
          color: const Color(0xFF39364B),
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () => openPlayer(context, ownerUid),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 4, 10, 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [
                    ProfileAvatar(name: ownerName, size: 32),
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: Color(0xFFB692F6),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _rebuildButton() {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      child:
          _rebuilding
              ? const Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
              : TextButton.icon(
                onPressed: _rebuild,
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(translate('DECK.REBUILD')),
              ),
    );
  }

  bool _lacksCardData(Map<String, dynamic> deck) {
    final houses = deck['houses'];
    if (houses is! List || houses.isEmpty) return false;
    final cards = (houses.first as Map)['cards'];
    if (cards is! List || cards.isEmpty) return false;
    return !(cards.first as Map).containsKey('rarity');
  }

  Widget _rebuildHint() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: DeckColors.surfaceSunken,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 16, color: DeckColors.textMuted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              translate('DECK.REBUILD_HINT'),
              style: const TextStyle(fontSize: 12, color: DeckColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _term(
    String value,
    String labelKey, {
    Color color = DeckColors.textPrimary,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          translate(labelKey),
          style: const TextStyle(fontSize: 11, color: DeckColors.textMuted),
        ),
      ],
    );
  }

  Widget _operator(String symbol) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Text(
        symbol,
        style: const TextStyle(fontSize: 20, color: DeckColors.textMuted),
      ),
    );
  }

  Widget _sasEquation(Map<String, dynamic> deck) {
    final sas = numField(deck, 'sas');
    final percentile = numField(deck, 'sasPercentile');
    final tier = sasTier(sas);

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: DeckColors.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _term(
                  formatStat(context, numField(deck, 'aerc')),
                  StatTrait.aerc.labelKey,
                ),
                _operator('+'),
                _term(
                  formatStat(context, numField(deck, 'synergy').abs()),
                  StatTrait.synergy.labelKey,
                  color: DeckColors.positive,
                ),
                _operator('−'),
                _term(
                  formatStat(context, numField(deck, 'antiSynergy').abs()),
                  'DECK.ANTI_SYNERGY_SHORT',
                  color: DeckColors.negative,
                ),
                _operator('='),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: tier.color,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        formatStat(context, sas),
                        style: GoogleFonts.cinzel(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: DeckColors.ink,
                          height: 1.1,
                        ),
                      ),
                      Text(
                        translate(StatTrait.sas.labelKey),
                        style: const TextStyle(
                          fontSize: 11,
                          color: DeckColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (percentile > 0) ...[
          const SizedBox(height: 8),
          Text(
            translate(
              'DECK.SAS_TOP',
              args: [
                topPercent(percentile).toString(),
                formatStat(context, percentile, decimals: 1),
              ],
            ),
            style: const TextStyle(fontSize: 12, color: DeckColors.textMuted),
          ),
        ],
      ],
    );
  }

  Widget _radar(Map<String, dynamic> deck) {
    final traits = StatTrait.values.where((t) => t.radarMax != null).toList();
    final values = [
      for (final t in traits)
        (numField(deck, t.field) / t.radarMax!).clamp(0, 1).toDouble(),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.maxWidth;
        final center = Offset(size / 2, size / 2 + 12);
        final radius = size * 0.30;
        const boxWidth = 120.0;

        return SizedBox(
          width: size,
          height: size + 24,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(painter: _RadarPainter(values, radius)),
              ),
              for (var i = 0; i < traits.length; i++)
                _radarLabel(
                  deck,
                  traits[i],
                  center +
                      Offset(
                            cos(-pi / 2 + i * pi / 3),
                            sin(-pi / 2 + i * pi / 3),
                          ) *
                          (radius + 24),
                  boxWidth,
                  textAbove: i == 0 || i == 1 || i == 5,
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _radarLabel(
    Map<String, dynamic> deck,
    StatTrait trait,
    Offset point,
    double width, {
    required bool textAbove,
  }) {
    const iconSize = 30.0;
    const textHeight = 16.0;
    const gap = 2.0;
    const height = iconSize + gap + textHeight;
    final decimals = trait == StatTrait.effectivePower ? 0 : 1;

    final icon = StatIcon(trait, size: iconSize);
    final text = SizedBox(
      height: textHeight,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text.rich(
          TextSpan(
            text: '${translate(trait.shortLabelKey)} · ',
            children: [
              TextSpan(
                text: formatStat(
                  context,
                  numField(deck, trait.field),
                  decimals: decimals,
                ),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          maxLines: 1,
          softWrap: false,
          style: const TextStyle(fontSize: 11, color: DeckColors.textPrimary),
        ),
      ),
    );

    return Positioned(
      left: point.dx - width / 2,
      top:
          textAbove
              ? point.dy - (height - iconSize / 2)
              : point.dy - iconSize / 2,
      width: width,
      height: height,
      child: Column(
        children:
            textAbove
                ? [text, const SizedBox(height: gap), icon]
                : [icon, const SizedBox(height: gap), text],
      ),
    );
  }

  Widget _houses(Map<String, dynamic> deck) {
    final houses = List<dynamic>.from(deck['houses'] ?? const []);

    return Column(
      children: [
        for (final house in houses)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _houseTile(house as Map<dynamic, dynamic>),
          ),
      ],
    );
  }

  Widget _houseTile(Map<dynamic, dynamic> house) {
    final name = '${house['name'] ?? ''}';
    final cards = List<dynamic>.from(house['cards'] ?? const []);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: DeckColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          leading: HouseAvatar(name: name, size: 36),
          title: Text(
            name,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
          ),
          subtitle: Text(
            translate('DECK.CARDS_IN_HOUSE', args: ['${cards.length}']),
            style: const TextStyle(fontSize: 12, color: DeckColors.textMuted),
          ),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final card in cards) _cardRow(card as Map<dynamic, dynamic>),
          ],
        ),
      ),
    );
  }

  static const _rarityColors = {
    'common': Color(0xFFA9A4BC),
    'uncommon': Color(0xFF4FB0F0),
    'rare': Color(0xFFFFC23D),
    'special': Color(0xFFD76BE8),
  };

  Widget _cardRow(Map<dynamic, dynamic> card) {
    final title = '${card['title'] ?? ''}';
    final url = '${card['url'] ?? ''}';
    final hasImage = url.isNotEmpty && card['url'] != null;
    final rarity = _rarityColors['${card['rarity'] ?? ''}'.toLowerCase()];

    final marks = [
      ('M', 'DECK.MARK.MAVERICK', const Color(0xFFFF8A73), card['maverick']),
      ('A', 'DECK.MARK.ANOMALY', const Color(0xFFD76BE8), card['anomaly']),
      ('L', 'DECK.MARK.LEGACY', const Color(0xFF4FB0F0), card['legacy']),
      ('E', 'DECK.MARK.ENHANCED', const Color(0xFF7BD66A), card['enhanced']),
    ].where((m) => m.$4 == true);

    final bonuses = <Widget>[];
    for (final bonus in CardBonus.values) {
      final raw = card[bonus.field];
      final count = raw is num ? raw.toInt() : 0;
      if (count <= 0) continue;
      if (count > 3) {
        bonuses.add(BonusIcon(bonus));
        bonuses.add(
          Text(
            '×$count',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: DeckColors.textPrimary,
            ),
          ),
        );
      } else {
        for (var i = 0; i < count; i++) {
          bonuses.add(BonusIcon(bonus));
        }
      }
    }

    return InkWell(
      onTap: hasImage ? () => showCardImage(context, title, url) : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Row(
          children: [
            SizedBox(
              width: 14,
              child:
                  rarity == null
                      ? null
                      : Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: rarity,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
            ),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  color: DeckColors.textPrimary,
                ),
              ),
            ),
            for (final m in marks)
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Semantics(
                  label: translate(m.$2),
                  child: ExcludeSemantics(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        border: Border.all(color: m.$3),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        m.$1,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: m.$3,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (hasImage)
              const Padding(
                padding: EdgeInsets.only(left: 8),
                child: Icon(
                  Icons.image_outlined,
                  size: 16,
                  color: DeckColors.textMuted,
                ),
              ),
            if (bonuses.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Row(mainAxisSize: MainAxisSize.min, children: bonuses),
              ),
          ],
        ),
      ),
    );
  }

  Widget _counts(Map<String, dynamic> deck) {
    const traits = [
      StatTrait.creatureCount,
      StatTrait.actionCount,
      StatTrait.artifactCount,
      StatTrait.upgradeCount,
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: DeckColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          for (final trait in traits)
            Expanded(
              child: Column(
                children: [
                  StatIcon(trait, size: 28),
                  const SizedBox(height: 4),
                  Text(
                    numField(deck, trait.field).round().toString(),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    translate(trait.labelKey),
                    style: const TextStyle(
                      fontSize: 11,
                      color: DeckColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _allTraits(Map<String, dynamic> deck) {
    const traits = [
      StatTrait.expectedAember,
      StatTrait.aemberControl,
      StatTrait.bonusAember,
      StatTrait.creatureControl,
      StatTrait.effectivePower,
      StatTrait.creatureProtection,
      StatTrait.efficiency,
      StatTrait.disruption,
      StatTrait.recursion,
      StatTrait.other,
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: DeckColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          for (var i = 0; i < traits.length; i++) ...[
            if (i > 0)
              const Divider(height: 1, thickness: 1, color: Color(0xFF2E2C37)),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  StatIcon(traits[i], size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          translate(traits[i].labelKey),
                          style: const TextStyle(fontSize: 14),
                        ),
                        Text(
                          translate(traits[i].category.labelKey),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF8F8AA3),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    formatStat(
                      context,
                      numField(deck, traits[i].field),
                      decimals: traits[i] == StatTrait.bonusAember ? 0 : 2,
                    ),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter(this.values, this.radius);
  final List<double> values;
  final double radius;

  Offset _point(Offset center, int i, double r) {
    final angle = -pi / 2 + i * pi / 3;
    return center + Offset(cos(angle), sin(angle)) * r;
  }

  Path _polygon(Offset center, List<double> fractions) {
    return Path()..addPolygon([
      for (var i = 0; i < fractions.length; i++)
        _point(center, i, radius * fractions[i]),
    ], true);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final guides = [
      (1 / 3, const Color(0xFF34313F), 1.0),
      (2 / 3, const Color(0xFF34313F), 1.0),
      (1.0, const Color(0xFF44404F), 1.2),
    ];
    for (final (fraction, color, width) in guides) {
      canvas.drawPath(
        _polygon(center, List.filled(values.length, fraction)),
        Paint()
          ..style = PaintingStyle.stroke
          ..color = color
          ..strokeWidth = width,
      );
    }

    final shape = _polygon(center, values);
    canvas.drawPath(
      shape,
      Paint()
        ..style = PaintingStyle.fill
        ..color = const Color(0xFFB692F6).withValues(alpha: 0.28),
    );
    canvas.drawPath(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = const Color(0xFFB692F6)
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_RadarPainter old) =>
      old.radius != radius || old.values != values;
}
