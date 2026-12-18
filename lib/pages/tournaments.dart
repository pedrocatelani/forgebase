import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:forgebase/components/background.dart';
import 'package:forgebase/components/crystal_nav_bar.dart';
import 'package:forgebase/components/sealed_deck_widgets.dart';
import 'package:forgebase/components/tournament_widgets.dart';
import 'package:forgebase/utils/tournaments.dart';
import 'package:forgebase/utils/translate.dart';

class _Entry {
  const _Entry(
    this.tournament,
    this.myMatch,
    this.opponent, {
    this.pendingDeck = false,
  });

  final Tournament tournament;
  final TournamentMatch? myMatch;
  final String opponent;
  final bool pendingDeck;
}

class TournamentsPage extends StatefulWidget {
  const TournamentsPage({super.key});

  @override
  State<TournamentsPage> createState() => _TournamentsPageState();
}

class _TournamentsPageState extends State<TournamentsPage> {
  final TournamentService _service = TournamentService();
  final String? _uid = FirebaseAuth.instance.currentUser?.uid;
  late Future<List<_Entry>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<_Entry>> _load() async {
    final tournaments = await _service.myTournaments();
    return Future.wait([for (final t in tournaments) _entryFor(t)]);
  }

  Future<_Entry> _entryFor(Tournament t) async {
    if (t.isFinished && t.sealed) {
      try {
        return _Entry(
          t,
          null,
          '',
          pendingDeck: await _service.hasPendingSealedDeck(t),
        );
      } catch (_) {
        return _Entry(t, null, '');
      }
    }
    if (!t.isRunning || _uid == null || !t.playerUids.contains(_uid)) {
      return _Entry(t, null, '');
    }
    try {
      final results = await Future.wait([
        _service.getMatches(t.code, round: t.currentRound),
        _service.getPlayers(t.code),
      ]);
      final matches = results[0] as List<TournamentMatch>;
      final players = results[1] as List<TournamentPlayer>;
      final mine = matches.where((m) => m.involves(_uid)).toList();
      if (mine.isEmpty) return _Entry(t, null, '');
      final match = mine.first;
      final opponentId = match.aUid == _uid ? match.b : match.a;
      final opponent = players.where((p) => p.id == opponentId).toList();
      return _Entry(t, match, opponent.isEmpty ? '' : opponent.first.name);
    } catch (_) {
      return _Entry(t, null, '');
    }
  }

  void _reload() {
    if (!mounted) return;
    setState(() {
      _future = _load();
    });
  }

  Future<void> _open(String route, {Object? arguments}) async {
    final code = await Navigator.pushNamed(
      context,
      route,
      arguments: arguments,
    );
    if (!mounted) return;
    if (code is String && code.isNotEmpty) {
      await Navigator.pushNamed(
        context,
        '/tournament',
        arguments: {'code': code},
      );
    }
    _reload();
  }

  void _onTapChange(int index) {
    final tab = NavTab.values[index];
    if (tab == NavTab.tournaments) return;
    Navigator.pushReplacementNamed(context, tab.route);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        extendBody: true,
        body: Stack(
          children: [
            const CustomBackground(),
            Positioned.fill(
              child: RefreshIndicator(
                onRefresh: () async {
                  _reload();
                  await _future.catchError((_) => <_Entry>[]);
                },
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 110),
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 12,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 2,
                          children: [
                            Text(
                              translate('TOURNAMENT.TITLE'),
                              style: titleStyle(24),
                            ),
                            Text(
                              translate('TOURNAMENT.SUBTITLE'),
                              style: const TextStyle(
                                fontSize: 14,
                                color: TColors.muted,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          spacing: 10,
                          children: [
                            Expanded(
                              child: TButton(
                                label: translate('TOURNAMENT.CREATE_SHORT'),
                                icon: Icons.add,
                                onPressed: () => _open('/tournament/create'),
                              ),
                            ),
                            Expanded(
                              child: TButton(
                                label: translate('TOURNAMENT.JOIN_SHORT'),
                                icon: Icons.key_outlined,
                                primary: false,
                                onPressed: () => _open('/tournament/join'),
                              ),
                            ),
                          ],
                        ),
                        FutureBuilder<List<_Entry>>(
                          future: _future,
                          builder: (context, snapshot) {
                            if (snapshot.hasError) return _error();
                            if (!snapshot.hasData) {
                              return const Padding(
                                padding: EdgeInsets.all(24),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              );
                            }
                            return _sections(snapshot.data!);
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: ForgebaseCrystalNavigationBar(
          currentIndex: NavTab.tournaments.index,
          onTap: _onTapChange,
        ),
      ),
    );
  }

  Widget _error() {
    return Column(
      spacing: 8,
      children: [
        Text(translate('TOURNAMENT.ERROR_LOAD'), textAlign: TextAlign.center),
        TLinkButton(label: translate('TOURNAMENT.RETRY'), onPressed: _reload),
      ],
    );
  }

  Widget _sections(List<_Entry> entries) {
    if (entries.isEmpty) {
      return TCard(
        child: Text(
          translate('TOURNAMENT.EMPTY'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: TColors.muted),
        ),
      );
    }
    Iterable<Widget> section(String key, bool Function(Tournament) test) {
      final list = entries.where((e) => test(e.tournament)).toList();
      if (list.isEmpty) return const [];
      return [TSectionTitle(translate(key)), for (final e in list) _card(e)];
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        ...section('TOURNAMENT.SECTION_RUNNING', (t) => t.isRunning),
        ...section('TOURNAMENT.SECTION_OPEN', (t) => t.isOpen),
        ...section('TOURNAMENT.SECTION_FINISHED', (t) => t.isFinished),
      ],
    );
  }

  String _subtitle(Tournament t) {
    final parts = <String>[
      if (t.isRunning)
        translate(
          'TOURNAMENT.ROUND_OF',
          namedArgs: {'n': '${t.currentRound}', 'total': '${t.rounds}'},
        )
      else
        translate(
          t.isOwner(_uid)
              ? 'TOURNAMENT.YOU_ORGANIZE'
              : 'TOURNAMENT.ORGANIZED_BY_SHORT',
          namedArgs: {'name': t.ownerName},
        ),
      if (!t.isRunning)
        translate('TOURNAMENT.ROUNDS_COUNT', namedArgs: {'n': '${t.rounds}'}),
      if (t.date != null) formatShortDate(context, t.date!),
      if (t.hasFee) formatMoney(t.fee!),
    ];
    return parts.join(' · ');
  }

  Widget _card(_Entry e) {
    final t = e.tournament;
    final points = _uid == null ? null : t.awards[_uid];
    return TCard(
      onTap: () => _open('/tournament', arguments: {'code': t.code}),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(t.name, style: titleStyle(16)),
                    Text(
                      _subtitle(t),
                      style: const TextStyle(
                        fontSize: 13,
                        color: TColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 6,
                children: [
                  if (t.isRunning)
                    TPill(
                      translate(
                        'TOURNAMENT.ROUND_PILL',
                        namedArgs: {'n': '${t.currentRound}'},
                      ),
                      background: const Color(0xFF8347E6),
                      foreground: Colors.white,
                    )
                  else if (t.isOpen)
                    TPill(
                      translate('TOURNAMENT.PILL_OPEN'),
                      border: const Color(0xFF6E6886),
                    )
                  else if (points != null)
                    TPill(
                      translate(
                        'TOURNAMENT.POINTS_PILL',
                        namedArgs: {'n': '$points'},
                      ),
                      background: TColors.gold,
                      foreground: TColors.bg,
                    )
                  else
                    TPill(
                      translate('TOURNAMENT.PILL_FINISHED'),
                      border: const Color(0xFF6E6886),
                    ),
                  if (t.sealed)
                    TPill(
                      translate('TOURNAMENT.SEALED'),
                      background: const Color(0xFF2E2540),
                      foreground: const Color(0xFFD3A0FF),
                      border: const Color(0xFF5A3BA8),
                    ),
                ],
              ),
            ],
          ),
          if (e.myMatch != null) _myTable(e),
          if (e.pendingDeck) const SealedListBanner(),
        ],
      ),
    );
  }

  Widget _myTable(_Entry e) {
    final m = e.myMatch!;
    String actionKey;
    if (m.isBye || m.isConfirmed) {
      actionKey = 'TOURNAMENT.STATUS_CONFIRMED';
    } else if (m.isDisputed) {
      actionKey = 'TOURNAMENT.STATUS_DISPUTED';
    } else if (m.isReported) {
      actionKey =
          m.reportedBy == _uid
              ? 'TOURNAMENT.STATUS_REPORTED'
              : 'TOURNAMENT.CONFIRM_RESULT';
    } else {
      actionKey = 'TOURNAMENT.REPORT_ACTION';
    }
    final label =
        m.isBye
            ? translate('TOURNAMENT.BYE')
            : translate(
              'TOURNAMENT.YOUR_TABLE_VS',
              namedArgs: {'name': e.opponent},
            );
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: TColors.chip,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        spacing: 10,
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
          Text(
            translate(actionKey),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: TColors.gold,
            ),
          ),
          const Icon(Icons.chevron_right, size: 18, color: TColors.gold),
        ],
      ),
    );
  }
}
