import 'package:flutter/material.dart';
import 'package:forgebase/components/tournament_widgets.dart';
import 'package:forgebase/utils/deck_format.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:forgebase/utils/tournaments.dart';

class MatchStatusPill extends StatelessWidget {
  const MatchStatusPill({
    super.key,
    required this.match,
    required this.hasGuest,
  });

  final TournamentMatch match;
  final bool hasGuest;

  @override
  Widget build(BuildContext context) {
    if (match.isConfirmed) {
      return TPill(
        translate('TOURNAMENT.STATUS_CONFIRMED'),
        background: const Color(0xFF1E3320),
        foreground: TColors.green,
        border: const Color(0xFF3E6B3F),
      );
    }
    if (match.isDisputed) {
      return TPill(
        translate('TOURNAMENT.STATUS_DISPUTED'),
        background: const Color(0xFF3A211C),
        foreground: TColors.red,
        border: const Color(0xFF7A3B30),
      );
    }
    if (match.isReported) {
      return TPill(
        translate('TOURNAMENT.STATUS_REPORTED'),
        background: const Color(0xFF3A2F14),
        foreground: TColors.gold,
        border: const Color(0xFF7A5F1E),
      );
    }
    if (hasGuest) {
      return TPill(
        translate('TOURNAMENT.STATUS_ORGANIZER'),
        background: const Color(0xFF25232D),
        foreground: const Color(0xFFD9D7E3),
        border: const Color(0xFF6E6886),
      );
    }
    return TPill(
      translate('TOURNAMENT.STATUS_PLAYING'),
      background: const Color(0xFF25232D),
      foreground: const Color(0xFFD9D7E3),
      border: const Color(0xFF6E6886),
    );
  }
}

class MatchCard extends StatelessWidget {
  const MatchCard({
    super.key,
    required this.match,
    required this.playerA,
    required this.playerB,
    required this.sealed,
    this.mine = false,
    this.note,
    this.actions = const [],
  });

  final TournamentMatch match;
  final TournamentPlayer? playerA;
  final TournamentPlayer? playerB;
  final bool sealed;
  final bool mine;
  final String? note;
  final List<Widget> actions;

  bool get _hasGuest =>
      !match.isBye &&
      ((playerA?.hasAccount == false) || (playerB?.hasAccount == false));

  @override
  Widget build(BuildContext context) {
    final decided = match.isConfirmed || match.isReported;
    return TCard(
      borderColor: mine ? TColors.primary : DeckColors.ink,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  translate(
                    mine ? 'TOURNAMENT.YOUR_TABLE' : 'TOURNAMENT.TABLE',
                    namedArgs: {'n': '${match.table}'},
                  ).toUpperCase(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                    color: mine ? TColors.primary : TColors.muted,
                  ),
                ),
              ),
              if (match.isBye)
                TPill(translate('TOURNAMENT.BYE'))
              else
                MatchStatusPill(match: match, hasGuest: _hasGuest),
            ],
          ),
          if (match.isBye)
            _Side(
              player: playerA,
              sealed: true,
              keys: null,
              winner: false,
              alignEnd: false,
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _Side(
                    player: playerA,
                    sealed: sealed,
                    keys: decided ? match.keysA : null,
                    winner: decided && match.winner == 'a',
                    alignEnd: false,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Text('×', style: TextStyle(color: TColors.muted)),
                ),
                Expanded(
                  child: _Side(
                    player: playerB,
                    sealed: sealed,
                    keys: decided ? match.keysB : null,
                    winner: decided && match.winner == 'b',
                    alignEnd: true,
                  ),
                ),
              ],
            ),
          if (note != null)
            Text(
              note!,
              style: const TextStyle(fontSize: 13, color: TColors.red),
            ),
          ...actions,
        ],
      ),
    );
  }
}

class _Side extends StatelessWidget {
  const _Side({
    required this.player,
    required this.sealed,
    required this.keys,
    required this.winner,
    required this.alignEnd,
  });

  final TournamentPlayer? player;
  final bool sealed;
  final int? keys;
  final bool winner;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final align = alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final p = player;
    return Column(
      crossAxisAlignment: align,
      spacing: 4,
      children: [
        Text(
          p?.name ?? '?',
          textAlign: alignEnd ? TextAlign.end : TextAlign.start,
          style: TextStyle(
            fontSize: 14,
            fontWeight: winner ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        if (p != null && !p.hasAccount)
          TPill(
            translate('TOURNAMENT.NO_ACCOUNT'),
            border: const Color(0xFF6E6886),
          ),
        if (!sealed && p != null && p.hasDeck)
          Text(
            '${p.deckName} · SAS ${p.deckSas.round()}',
            textAlign: alignEnd ? TextAlign.end : TextAlign.start,
            style: const TextStyle(fontSize: 12, color: DeckColors.textMuted),
          ),
        if (keys != null) TKeys(keys!),
        if (winner)
          TPill(
            translate('TOURNAMENT.WON'),
            background: TColors.gold,
            foreground: TColors.bg,
          ),
      ],
    );
  }
}
