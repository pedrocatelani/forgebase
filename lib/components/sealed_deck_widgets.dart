import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:forgebase/components/badge_icon.dart';
import 'package:forgebase/components/tournament_widgets.dart';
import 'package:forgebase/utils/badges.dart';
import 'package:forgebase/utils/deck_format.dart';
import 'package:forgebase/utils/swiss.dart';
import 'package:forgebase/utils/tournaments.dart';
import 'package:forgebase/utils/translate.dart';

const _goldBg = Color(0xFF2B2716);
const _goldBorder = Color(0xFF7A5A1E);
const _goldText = Color(0xFFE8D9AE);
const _goldTitle = Color(0xFFFFD467);
const _goldButton = Color(0xFFFFC23D);
const _goldButtonText = Color(0xFF1B1020);
const _greenBg = Color(0xFF1F2A22);
const _greenBorder = Color(0xFF2F6B3A);

Color sealedTierBackground(BadgeTier tier) => switch (tier) {
  BadgeTier.darkAember => const Color(0xFF2E2540),
  BadgeTier.aember => const Color(0xFF2B2716),
  _ => const Color(0xFF25232D),
};

Color sealedTierBorder(BadgeTier tier) => switch (tier) {
  BadgeTier.darkAember => const Color(0xFF5A3BA8),
  BadgeTier.aember => const Color(0xFF7A5A1E),
  _ => const Color(0xFF6E6886),
};

Color sealedTierText(BadgeTier tier) => switch (tier) {
  BadgeTier.darkAember => const Color(0xFFD3A0FF),
  BadgeTier.aember => const Color(0xFFFFC23D),
  _ => const Color(0xFFD9D7E3),
};

String sealedPlaceLabel(int place) =>
    place >= 1 && place <= 3
        ? translate('TOURNAMENT.PLACE_$place')
        : translate('TOURNAMENT.PLACE_N', namedArgs: {'n': '$place'});

String sealedNoteKey(int place) => switch (sealedTierForPlace(place)) {
  BadgeTier.darkAember => 'TOURNAMENT.SEALED_NOTE_CHAMPION',
  BadgeTier.aember => 'TOURNAMENT.SEALED_NOTE_PODIUM',
  _ => 'TOURNAMENT.SEALED_NOTE_PLAYED',
};

class SealedPendingCard extends StatelessWidget {
  const SealedPendingCard({
    super.key,
    required this.onScan,
    required this.onManual,
  });

  final VoidCallback onScan;
  final VoidCallback onManual;

  @override
  Widget build(BuildContext context) {
    return TCard(
      color: _goldBg,
      borderColor: _goldBorder,
      shadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              const ExcludeSemantics(
                child: Icon(Icons.qr_code_2, color: _goldTitle, size: 36),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      translate('TOURNAMENT.SEALED_PENDING_TITLE'),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: _goldTitle,
                      ),
                    ),
                    Text(
                      translate('TOURNAMENT.SEALED_PENDING_TEXT'),
                      style: const TextStyle(fontSize: 13, color: _goldText),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Row(
            spacing: 10,
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onScan,
                  icon: const Icon(Icons.qr_code_scanner, size: 18),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(translate('TOURNAMENT.SEALED_SCAN')),
                  ),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    backgroundColor: _goldButton,
                    foregroundColor: _goldButtonText,
                    iconColor: _goldButtonText,
                    elevation: 0,
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onManual,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(translate('TOURNAMENT.SEALED_TYPE_ID')),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    foregroundColor: _goldTitle,
                    iconColor: _goldTitle,
                    side: const BorderSide(color: _goldBorder, width: 2),
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class SealedLinkedCard extends StatelessWidget {
  const SealedLinkedCard({
    super.key,
    required this.player,
    required this.place,
    required this.onChange,
  });

  final TournamentPlayer player;
  final int place;
  final VoidCallback? onChange;

  @override
  Widget build(BuildContext context) {
    final tier = sealedTierForPlace(place);
    return TCard(
      color: _greenBg,
      borderColor: _greenBorder,
      shadow: false,
      child: Row(
        spacing: 12,
        children: [
          BadgeIcon(badge: ForgeBadge.tournament, tier: tier, width: 44),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  translate(
                    'TOURNAMENT.SEALED_REGISTERED',
                    namedArgs: {'place': sealedPlaceLabel(place)},
                  ),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: TColors.green,
                  ),
                ),
                Text(
                  player.deckName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  '${formatExpansion(player.deckExpansion)} · SAS ${player.deckSas.round()}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: DeckColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: translate('TOURNAMENT.SEALED_CHANGE'),
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            icon: const Icon(Icons.swap_horiz, color: TColors.green),
            onPressed: onChange,
          ),
        ],
      ),
    );
  }
}

class SealedDecksSection extends StatelessWidget {
  const SealedDecksSection({
    super.key,
    required this.standings,
    required this.players,
    required this.myUid,
    required this.thumbs,
  });

  final List<Standing> standings;
  final List<TournamentPlayer> players;
  final String? myUid;
  final Map<String, Uint8List?> thumbs;

  @override
  Widget build(BuildContext context) {
    final byId = {for (final p in players) p.id: p};
    final accounts = players.where((p) => p.hasAccount).length;
    final done = players.where((p) => p.hasAccount && p.hasDeck).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TSectionTitle(translate('TOURNAMENT.SEALED_DECKS_TITLE')),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                translate(
                  'TOURNAMENT.SEALED_DECKS_COUNT',
                  namedArgs: {'done': '$done', 'total': '$accounts'},
                ),
                style: const TextStyle(fontSize: 12, color: TColors.muted),
              ),
            ),
          ],
        ),
        for (final s in standings)
          if (byId[s.player.id] != null) _row(s.rank, byId[s.player.id]!),
      ],
    );
  }

  Widget _row(int rank, TournamentPlayer p) {
    final isSelf = p.hasAccount && p.uid == myUid;
    final String subtitle;
    final String pill;
    final bool done = p.hasDeck;
    if (!p.hasAccount) {
      subtitle = translate('TOURNAMENT.SEALED_NO_ACCOUNT_ROW');
      pill = translate('TOURNAMENT.NO_ACCOUNT');
    } else if (done) {
      subtitle = '${p.deckName} · ${formatExpansion(p.deckExpansion)}';
      pill = 'SAS ${p.deckSas.round()}';
    } else {
      subtitle = translate('TOURNAMENT.SEALED_NOT_REGISTERED');
      pill = translate('TOURNAMENT.SEALED_PENDING_PILL');
    }
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFF34313F))),
      ),
      child: Row(
        spacing: 10,
        children: [
          SizedBox(
            width: 36,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                sealedPlaceLabel(rank),
                maxLines: 1,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: TColors.muted,
                ),
              ),
            ),
          ),
          TPlayerAvatar(player: p, size: 36, image: thumbs[p.uid]),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isSelf
                      ? '${p.name} ${translate('TOURNAMENT.SEALED_YOU')}'
                      : p.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: DeckColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (done)
            TPill(
              pill,
              background: const Color(0xFF1F2A22),
              foreground: TColors.green,
              border: _greenBorder,
            )
          else if (!p.hasAccount)
            TPill(pill, border: const Color(0xFF6E6886))
          else
            TPill(
              pill,
              background: _goldBg,
              foreground: _goldTitle,
              border: _goldBorder,
            ),
        ],
      ),
    );
  }
}

class SealedListBanner extends StatelessWidget {
  const SealedListBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _goldBg,
        border: Border.all(color: _goldBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        spacing: 10,
        children: [
          const Icon(Icons.qr_code_2, size: 20, color: _goldTitle),
          Expanded(
            child: Text(
              translate('TOURNAMENT.SEALED_LIST_BANNER'),
              style: const TextStyle(fontSize: 14, color: _goldText),
            ),
          ),
          Text(
            translate('TOURNAMENT.SEALED_LIST_SCAN'),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: _goldTitle,
            ),
          ),
          const Icon(Icons.chevron_right, size: 18, color: _goldTitle),
        ],
      ),
    );
  }
}
