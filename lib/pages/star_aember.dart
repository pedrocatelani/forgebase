import 'package:flutter/material.dart';
import 'package:forgebase/components/forge_card.dart';
import 'package:forgebase/components/star_aember_icon.dart';
import 'package:forgebase/components/sub_page.dart';
import 'package:forgebase/theme/forge_theme.dart';
import 'package:forgebase/utils/star_aember.dart';
import 'package:forgebase/utils/star_aember_service.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:google_fonts/google_fonts.dart';

class StarAemberPage extends StatefulWidget {
  const StarAemberPage({super.key});

  @override
  State<StarAemberPage> createState() => _StarAemberPageState();
}

class _StarAemberPageState extends State<StarAemberPage> {
  StarAemberSummary? _summary;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final summary = await StarAemberService().summary();
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fb = context.fb;
    final summary = _summary;
    Widget body;
    if (summary != null) {
      body = _content(context, summary);
    } else if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      body = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            Text(
              translate('THEMES.LOAD_ERROR'),
              style: TextStyle(color: fb.muted, fontSize: 16),
            ),
            ElevatedButton(
              onPressed: _load,
              child: Text(translate('THEMES.RETRY')),
            ),
          ],
        ),
      );
    }
    return SubPage(title: translate('THEMES.STAR_AEMBER'), child: body);
  }

  Widget _heading(BuildContext context, String key) {
    return Text(
      translate(key),
      style: GoogleFonts.cinzel(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: context.fb.title,
      ),
    );
  }

  Widget _content(BuildContext context, StarAemberSummary summary) {
    final fb = context.fb;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 56, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          ForgeCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              spacing: 14,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 12,
                  children: [
                    const StarAemberIcon(size: 44),
                    Text(
                      '${summary.available}',
                      style: GoogleFonts.cinzel(
                        fontSize: 48,
                        fontWeight: FontWeight.w700,
                        color: fb.secondary,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    _stat(context, summary.totalEarned, 'THEMES.EARNED'),
                    _stat(context, summary.totalSpent, 'THEMES.SPENT'),
                    _stat(context, summary.available, 'THEMES.AVAILABLE'),
                  ],
                ),
              ],
            ),
          ),
          _progress(context, summary),
          _heading(context, 'THEMES.ACHIEVEMENTS'),
          ForgeCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(
              children: [
                _achievement(
                  context,
                  'THEMES.ROW_DECKS',
                  deckMilestones(summary.deckCount),
                  summary.fromDecks,
                ),
                _achievement(
                  context,
                  'THEMES.ROW_PLAYED',
                  summary.played,
                  summary.fromPlayed,
                ),
                _achievement(
                  context,
                  'THEMES.ROW_PODIUMS',
                  summary.podiums.length,
                  summary.fromPodiums,
                ),
                _achievement(
                  context,
                  'THEMES.ROW_ORGANIZED',
                  summary.organized,
                  summary.fromOrganized,
                  last: true,
                ),
              ],
            ),
          ),
          _heading(context, 'THEMES.EARN_TITLE'),
          ForgeCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(
              children: [
                _earnRow(
                  context,
                  translate(
                    'THEMES.EARN_DECKS',
                    namedArgs: {'n': '$decksPerMilestone'},
                  ),
                  decksMilestoneReward,
                ),
                _earnRow(
                  context,
                  translate('THEMES.EARN_PLAYED'),
                  playedReward,
                ),
                for (final place in [1, 2, 3])
                  _earnRow(
                    context,
                    translate('THEMES.EARN_PODIUM_$place'),
                    podiumReward(place),
                  ),
                _earnRow(
                  context,
                  translate(
                    'THEMES.EARN_ORGANIZED',
                    namedArgs: {'n': '$organizedMinPlayers'},
                  ),
                  organizedReward,
                  last: true,
                ),
              ],
            ),
          ),
          Text(
            translate('THEMES.EARN_PODIUM_NOTE'),
            style: TextStyle(fontSize: 13, color: fb.muted, height: 1.4),
          ),
          Text(
            translate('THEMES.EARN_NOTE'),
            style: TextStyle(fontSize: 13, color: fb.muted, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _stat(BuildContext context, int value, String labelKey) {
    final fb = context.fb;
    return Expanded(
      child: Column(
        children: [
          Text(
            '$value',
            style: GoogleFonts.cinzel(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: fb.title,
            ),
          ),
          Text(
            translate(labelKey),
            style: TextStyle(fontSize: 13, color: fb.muted),
          ),
        ],
      ),
    );
  }

  Widget _progress(BuildContext context, StarAemberSummary summary) {
    final fb = context.fb;
    return ForgeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  translate('THEMES.NEXT_MILESTONE'),
                  style: GoogleFonts.cinzel(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: fb.title,
                  ),
                ),
              ),
              Text(
                '${summary.decksIntoMilestone}/$decksPerMilestone',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: fb.secondary,
                ),
              ),
            ],
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              minHeight: 10,
              value: summary.decksIntoMilestone / decksPerMilestone,
              backgroundColor: fb.sunken,
              color: fb.secondary,
            ),
          ),
          Text(
            translate(
              'THEMES.NEXT_MILESTONE_INFO',
              namedArgs: {
                'n': '${summary.decksToNextMilestone}',
                'reward': '$decksMilestoneReward',
              },
            ),
            style: TextStyle(fontSize: 14, color: fb.muted),
          ),
        ],
      ),
    );
  }

  Widget _reward(BuildContext context, int value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 5,
      children: [
        Text(
          '+$value',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: context.fb.secondary,
          ),
        ),
        const StarAemberIcon(size: 14),
      ],
    );
  }

  Widget _row(BuildContext context, List<Widget> children, bool last) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(spacing: 10, children: children),
        ),
        if (!last) Divider(height: 1, color: context.fb.divider),
      ],
    );
  }

  Widget _achievement(
    BuildContext context,
    String labelKey,
    int count,
    int value, {
    bool last = false,
  }) {
    final fb = context.fb;
    return _row(context, [
      Expanded(
        child: Text(
          translate(labelKey),
          style: TextStyle(fontSize: 15, color: fb.text),
        ),
      ),
      Text('×$count', style: TextStyle(color: fb.muted)),
      SizedBox(
        width: 64,
        child: Align(
          alignment: Alignment.centerRight,
          child: _reward(context, value),
        ),
      ),
    ], last);
  }

  Widget _earnRow(
    BuildContext context,
    String label,
    int reward, {
    bool last = false,
  }) {
    final fb = context.fb;
    return _row(context, [
      Expanded(
        child: Text(
          label,
          style: TextStyle(fontSize: 14, color: fb.text, height: 1.3),
        ),
      ),
      _reward(context, reward),
    ], last);
  }
}
