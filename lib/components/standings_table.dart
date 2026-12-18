import 'package:flutter/material.dart';
import 'package:forgebase/components/tournament_widgets.dart';
import 'package:forgebase/theme/forge_theme.dart';
import 'package:forgebase/utils/swiss.dart';
import 'package:forgebase/utils/translate.dart';

class StandingsTable extends StatelessWidget {
  const StandingsTable({
    super.key,
    required this.standings,
    this.awards = const {},
    this.myUid,
    this.showLegend = true,
  });

  final List<Standing> standings;
  final Map<String, int> awards;
  final String? myUid;
  final bool showLegend;

  TextStyle _headStyle(BuildContext context) => TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.bold,
    color: context.fb.muted,
    letterSpacing: 0.6,
  );

  Widget _cell(String text, double width, {TextStyle? style}) => SizedBox(
    width: width,
    child: Text(text, textAlign: TextAlign.center, style: style),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        TCard(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      child: Text('#', style: _headStyle(context)),
                    ),
                    Expanded(
                      child: Text(
                        translate('TOURNAMENT.COL_PLAYER').toUpperCase(),
                        style: _headStyle(context),
                      ),
                    ),
                    _cell(
                      translate('TOURNAMENT.COL_RECORD'),
                      44,
                      style: _headStyle(context),
                    ),
                    _cell('SoS', 34, style: _headStyle(context)),
                    _cell('SoSE', 38, style: _headStyle(context)),
                    _cell(
                      translate('TOURNAMENT.COL_KEYS'),
                      34,
                      style: _headStyle(context),
                    ),
                  ],
                ),
              ),
              for (final s in standings) _row(context, s),
            ],
          ),
        ),
        if (showLegend) _legend(context),
      ],
    );
  }

  Widget _row(BuildContext context, Standing s) {
    final mine = myUid != null && s.player.uid == myUid;
    final points = awards[s.player.uid];
    final diff = s.keyDiff > 0 ? '+${s.keyDiff}' : '${s.keyDiff}';
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      color: mine ? context.fb.hdr.withValues(alpha: 0.5) : null,
      child: Row(
        children: [
          SizedBox(
            width: 24,
            child: Text(
              '${s.rank}',
              style: TextStyle(
                fontFamily: titleStyle().fontFamily,
                fontWeight: FontWeight.bold,
                color: s.rank <= 3 ? TColors.gold : context.fb.text,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      s.player.name,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: mine ? FontWeight.bold : FontWeight.normal,
                        decoration:
                            s.player.dropped
                                ? TextDecoration.lineThrough
                                : null,
                      ),
                    ),
                    if (!s.player.hasAccount)
                      TPill(
                        translate('TOURNAMENT.NO_ACCOUNT'),
                        border: context.fb.divider,
                      ),
                  ],
                ),
                if (points != null)
                  Text(
                    translate(
                      'TOURNAMENT.POINTS_SHORT',
                      namedArgs: {'n': '$points'},
                    ),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: TColors.gold,
                    ),
                  ),
              ],
            ),
          ),
          _cell(
            '${s.wins}–${s.losses}',
            44,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          _cell('${s.sos}', 34),
          _cell('${s.sose}', 38),
          _cell(
            diff,
            34,
            style: TextStyle(
              color:
                  s.keyDiff > 0
                      ? TColors.green
                      : s.keyDiff < 0
                      ? TColors.red
                      : context.fb.text,
            ),
          ),
        ],
      ),
    );
  }

  Widget _legend(BuildContext context) {
    return TCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Text(
            translate('TOURNAMENT.TIEBREAK_TITLE'),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          for (var i = 1; i <= 6; i++)
            Text(
              '$i. ${translate('TOURNAMENT.TIEBREAK_$i')}',
              style: TextStyle(fontSize: 13, color: context.fb.muted),
            ),
        ],
      ),
    );
  }
}
