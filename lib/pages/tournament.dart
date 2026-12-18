import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:forgebase/components/background.dart';
import 'package:forgebase/components/deck_picker_sheet.dart';
import 'package:forgebase/components/fee_card.dart';
import 'package:forgebase/components/match_card.dart';
import 'package:forgebase/components/profile_header.dart';
import 'package:forgebase/components/report_sheet.dart';
import 'package:forgebase/components/sealed_deck_widgets.dart';
import 'package:forgebase/components/standings_table.dart';
import 'package:forgebase/components/tournament_widgets.dart';
import 'package:forgebase/utils/_firebase_collections.dart';
import 'package:forgebase/utils/deck_format.dart';
import 'package:forgebase/utils/swiss.dart';
import 'package:forgebase/utils/tournaments.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:google_fonts/google_fonts.dart';

class TournamentPage extends StatefulWidget {
  const TournamentPage({super.key});

  @override
  State<TournamentPage> createState() => _TournamentPageState();
}

class _TournamentPageState extends State<TournamentPage> {
  final TournamentService _service = TournamentService();
  final String? _uid = FirebaseAuth.instance.currentUser?.uid;

  String _code = '';
  bool _started = false;
  bool _loaded = false;
  bool _error = false;
  Tournament? _tournament;
  List<TournamentPlayer> _players = const [];
  List<TournamentMatch> _matches = const [];
  final List<StreamSubscription<Object?>> _subs = [];
  bool _busy = false;
  int _tab = 0;
  bool _profileSynced = false;
  final Map<String, Uint8List?> _thumbs = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final args = ModalRoute.of(context)?.settings.arguments;
    _code = args is Map ? '${args['code'] ?? ''}' : '';
    if (_code.isEmpty) {
      _loaded = true;
      return;
    }
    _listen();
  }

  void _onError(Object _) {
    if (mounted) setState(() => _error = true);
  }

  void _listen() {
    _subs.add(
      _service.tournamentStream(_code).listen((t) {
        if (!mounted) return;
        setState(() {
          _tournament = t;
          _loaded = true;
          _error = false;
        });
        _syncProfileOnce(t);
      }, onError: _onError),
    );
    _subs.add(
      _service.playersStream(_code).listen((list) {
        if (!mounted) return;
        setState(() => _players = list);
        _loadThumbs(list);
      }, onError: _onError),
    );
    _subs.add(
      _service.matchesStream(_code).listen((list) {
        if (mounted) setState(() => _matches = list);
      }, onError: _onError),
    );
  }

  void _loadThumbs(List<TournamentPlayer> list) {
    for (final p in list) {
      if (!p.hasAccount || _thumbs.containsKey(p.uid)) continue;
      _thumbs[p.uid] = null;
      FirebaseColletion()
          .getProfile(p.uid)
          .then((profile) {
            final thumb = profile?.thumb;
            if (!mounted || thumb == null) return;
            setState(() => _thumbs[p.uid] = thumb);
          })
          .catchError((_) {});
    }
  }

  void _syncProfileOnce(Tournament? t) {
    if (_profileSynced || t == null || !t.isFinished) return;
    if (_uid != null && t.awards.containsKey(_uid)) {
      _profileSynced = true;
      FirebaseColletion().syncProfile().catchError((_) {});
    }
  }

  @override
  void dispose() {
    for (final sub in _subs) {
      sub.cancel();
    }
    super.dispose();
  }

  bool get _isOwner => _tournament?.isOwner(_uid) ?? false;

  TournamentPlayer? get _me {
    for (final p in _players) {
      if (_uid != null && p.uid == _uid) return p;
    }
    return null;
  }

  TournamentPlayer? _player(String id) {
    for (final p in _players) {
      if (p.id == id) return p;
    }
    return null;
  }

  Future<void> _run(Future<void> Function() action, {String? success}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted && success != null) {
        showTournamentSnack(context, translate(success));
      }
    } catch (error) {
      if (mounted) showTournamentSnack(context, tournamentError(error));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<bool> _ask(
    String titleKey,
    String textKey,
    String confirmKey, {
    Map<String, String>? args,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(translate(titleKey, namedArgs: args)),
            content: Text(translate(textKey, namedArgs: args)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(translate('TOURNAMENT.KEEP')),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(
                  translate(confirmKey),
                  style: const TextStyle(color: TColors.red),
                ),
              ),
            ],
          ),
    );
    return result == true;
  }

  @override
  Widget build(BuildContext context) {
    final t = _tournament;
    return Scaffold(
      body: Stack(
        children: [
          const CustomBackground(),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                  child: Row(
                    children: [
                      TBackButton(tooltip: translate('COMMON.BACK')),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t?.name ?? translate('TOURNAMENT.TITLE'),
                              style: titleStyle(18),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (t != null)
                              Text(
                                _headerSubtitle(t),
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: TColors.muted,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(child: _content()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _headerSubtitle(Tournament t) {
    final role =
        _isOwner
            ? translate('TOURNAMENT.YOU_ORGANIZE_SHORT')
            : translate(
              'TOURNAMENT.ORGANIZED_BY',
              namedArgs: {'name': t.ownerName},
            );
    if (t.isRunning) {
      final round = translate(
        'TOURNAMENT.ROUND_OF',
        namedArgs: {'n': '${t.currentRound}', 'total': '${t.rounds}'},
      );
      return '$round · $role';
    }
    if (t.isFinished) {
      return translate(
        'TOURNAMENT.FINISHED_SUBTITLE',
        namedArgs: {'rounds': '${t.rounds}', 'players': '${_players.length}'},
      );
    }
    return [
      if (t.date != null) formatShortDate(context, t.date!),
      role,
    ].join(' · ');
  }

  Widget _content() {
    if (!_loaded) return const Center(child: CircularProgressIndicator());
    final t = _tournament;
    if (_error && t == null) {
      return Center(child: Text(translate('TOURNAMENT.ERROR_LOAD')));
    }
    if (t == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            translate('TOURNAMENT.ERROR_NOT_FOUND'),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    final body = switch (t.status) {
      'running' => _running(t),
      'finished' => _finished(t),
      _ => _open(t),
    };
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: body,
        ),
      ],
    );
  }

  List<Widget> _open(Tournament t) {
    final me = _me;
    final accounts = _players.where((p) => p.hasAccount).length;
    final suggested = suggestedRounds(_players.length);
    return [
      TCard(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    translate('TOURNAMENT.CODE_LABEL'),
                    style: const TextStyle(fontSize: 12, color: TColors.muted),
                  ),
                  Text(
                    t.code.split('').join(' '),
                    style: GoogleFonts.cinzel(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: TColors.gold,
                    ),
                  ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: t.code));
                if (mounted) {
                  showTournamentSnack(
                    context,
                    translate('TOURNAMENT.CODE_COPIED'),
                  );
                }
              },
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                backgroundColor: TColors.chip,
                foregroundColor: DeckColors.textPrimary,
              ),
              icon: const Icon(Icons.copy, size: 16),
              label: Text(translate('TOURNAMENT.COPY_CODE')),
            ),
          ],
        ),
      ),
      if (_isOwner)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Text(
              translate('TOURNAMENT.FIELD_ROUNDS'),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: TColors.muted,
              ),
            ),
            Row(
              spacing: 14,
              children: [
                TStepper(
                  value: t.rounds,
                  onChanged:
                      _busy
                          ? (_) {}
                          : (v) => _run(() => _service.setRounds(t.code, v)),
                  decreaseLabel: translate('TOURNAMENT.ROUNDS_DECREASE'),
                  increaseLabel: translate('TOURNAMENT.ROUNDS_INCREASE'),
                ),
                Expanded(
                  child: Text(
                    translate(
                      'TOURNAMENT.ROUNDS_SUGGEST',
                      namedArgs: {
                        'players': '${_players.length}',
                        'n': '$suggested',
                      },
                    ),
                    style: const TextStyle(fontSize: 13, color: TColors.muted),
                  ),
                ),
              ],
            ),
          ],
        )
      else
        Text(
          translate('TOURNAMENT.ROUNDS_COUNT', namedArgs: {'n': '${t.rounds}'}),
          style: const TextStyle(color: TColors.muted),
        ),
      if (t.sealed)
        Align(
          alignment: Alignment.centerLeft,
          child: TPill(
            translate('TOURNAMENT.SEALED'),
            background: const Color(0xFF2E2540),
            foreground: const Color(0xFFD3A0FF),
            border: const Color(0xFF5A3BA8),
          ),
        ),
      if (t.hasFee) FeeCard(fee: t.fee!, pixKey: t.pixKey),
      _pointsCard(t, accounts),
      Row(
        children: [
          Expanded(
            child: Text(
              translate(
                'TOURNAMENT.PLAYERS_COUNT',
                namedArgs: {'n': '${_players.length}'},
              ),
              style: titleStyle(18),
            ),
          ),
          if (_isOwner)
            TextButton.icon(
              onPressed:
                  () => Navigator.pushNamed(
                    context,
                    '/tournament/add-player',
                    arguments: {'code': t.code},
                  ),
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                backgroundColor: TColors.chip,
                foregroundColor: DeckColors.textPrimary,
              ),
              icon: const Icon(Icons.add, size: 18),
              label: Text(translate('TOURNAMENT.ADD')),
            ),
        ],
      ),
      if (_players.isEmpty)
        Text(
          translate('TOURNAMENT.NO_PLAYERS'),
          style: const TextStyle(color: TColors.muted),
        )
      else
        Column(children: [for (final p in _players) _playerRow(t, p)]),
      if (_isOwner && me == null)
        TButton(
          label: translate('TOURNAMENT.PLAY_JOIN'),
          primary: false,
          icon: Icons.person_add_alt_1_outlined,
          onPressed: _busy ? null : () => _run(() => _service.join(t)),
        ),
      if (me != null && !t.sealed)
        TButton(
          label: translate(
            me.hasDeck
                ? 'TOURNAMENT.CHANGE_DECK'
                : 'TOURNAMENT.PICK_DECK_ACTION',
          ),
          primary: false,
          icon: Icons.style_outlined,
          onPressed: _busy ? null : () => _changeDeck(t, me),
        ),
      if (_isOwner) ...[
        TLinkButton(
          label: translate('TOURNAMENT.EDIT_INFO'),
          icon: Icons.edit_outlined,
          onPressed:
              () => Navigator.pushNamed(
                context,
                '/tournament/create',
                arguments: {'code': t.code},
              ),
        ),
        TButton(
          label: translate('TOURNAMENT.START'),
          loading: _busy,
          onPressed:
              _players.length < 2
                  ? null
                  : () => _run(() => _service.start(t.code)),
        ),
        Text(
          translate(
            _players.length < 2
                ? 'TOURNAMENT.START_MIN'
                : 'TOURNAMENT.START_NOTE',
          ),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, color: TColors.muted),
        ),
        TButton(
          label: translate('TOURNAMENT.CANCEL'),
          danger: true,
          onPressed: _busy ? null : () => _cancel(t),
        ),
      ] else if (me != null)
        TButton(
          label: translate('TOURNAMENT.LEAVE'),
          danger: true,
          onPressed: _busy ? null : () => _leave(t),
        ),
    ];
  }

  Widget _pointsCard(Tournament t, int accounts) {
    String text;
    var valid = false;
    final table = awardTable(accounts);
    if (accounts < 4) {
      text = translate(
        'TOURNAMENT.POINTS_NEED_ACCOUNTS',
        namedArgs: {'n': '${4 - accounts}'},
      );
    } else if (t.rounds < 3) {
      text = translate('TOURNAMENT.POINTS_NEED_ROUNDS');
    } else {
      valid = true;
      text = translate(
        'TOURNAMENT.POINTS_VALID',
        namedArgs: {
          'accounts': '$accounts',
          'p1': '${table[0]}',
          'p2': '${table[1]}',
          'p3': '${table[2]}',
        },
      );
    }
    return TCard(
      shadow: false,
      color: const Color(0xFF241E36),
      borderColor: const Color(0xFF5A3BA8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Icon(
            Icons.emoji_events_outlined,
            color: valid ? TColors.gold : TColors.muted,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  translate(
                    valid
                        ? 'TOURNAMENT.POINTS_TITLE'
                        : 'TOURNAMENT.POINTS_TITLE_NONE',
                  ),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  text,
                  style: const TextStyle(fontSize: 13, color: TColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _playerRow(Tournament t, TournamentPlayer p) {
    final subtitle =
        t.sealed
            ? null
            : p.hasDeck
            ? '${p.deckName} · SAS ${p.deckSas.round()}'
            : translate('TOURNAMENT.NO_DECK_INFO');
    final isSelf = p.uid.isNotEmpty && p.uid == _uid;
    final canRemove = _isOwner || isSelf;
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFF34313F))),
      ),
      child: Row(
        spacing: 12,
        children: [
          TPlayerAvatar(player: p, size: 40, image: _thumbs[p.uid]),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      p.name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    if (!p.hasAccount)
                      TPill(
                        translate('TOURNAMENT.NO_ACCOUNT'),
                        border: const Color(0xFF6E6886),
                      ),
                    if (p.uid.isNotEmpty && p.uid == t.ownerUid)
                      Text(
                        translate('TOURNAMENT.ORGANIZER_TAG'),
                        style: const TextStyle(
                          fontSize: 12,
                          color: TColors.muted,
                        ),
                      ),
                  ],
                ),
                if (subtitle != null)
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: DeckColors.textMuted,
                    ),
                  ),
              ],
            ),
          ),
          if (canRemove)
            IconButton(
              tooltip: translate(
                'TOURNAMENT.REMOVE_PLAYER',
                namedArgs: {'name': p.name},
              ),
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              icon: const Icon(Icons.close, size: 20),
              onPressed:
                  _busy ? null : () => isSelf ? _leave(t) : _remove(t, p),
            ),
        ],
      ),
    );
  }

  Future<void> _changeDeck(Tournament t, TournamentPlayer me) async {
    final pick = await showDeckPicker(context, selectedId: me.deckId);
    if (pick == null || !mounted) return;
    await _run(() => _service.setDeck(t.code, me.id, pick.deck));
  }

  Future<void> _cancel(Tournament t) async {
    final ok = await _ask(
      'TOURNAMENT.CANCEL_TITLE',
      'TOURNAMENT.CANCEL_TEXT',
      'TOURNAMENT.CANCEL_CONFIRM',
    );
    if (!ok || !mounted) return;
    final navigator = Navigator.of(context);
    await _run(() async {
      await _service.cancel(t.code);
      if (mounted) navigator.pop();
    });
  }

  Future<void> _remove(Tournament t, TournamentPlayer p) async {
    final ok = await _ask(
      'TOURNAMENT.REMOVE_TITLE',
      'TOURNAMENT.REMOVE_TEXT',
      'TOURNAMENT.REMOVE_CONFIRM',
      args: {'name': p.name},
    );
    if (!ok || !mounted) return;
    await _run(() => _service.removePlayer(t.code, p));
  }

  Future<void> _leave(Tournament t) async {
    final ok = await _ask(
      'TOURNAMENT.LEAVE_TITLE',
      'TOURNAMENT.LEAVE_TEXT',
      'TOURNAMENT.LEAVE_CONFIRM',
    );
    if (!ok || !mounted) return;
    final navigator = Navigator.of(context);
    await _run(() async {
      await _service.leave(t.code);
      if (mounted && !_isOwner) navigator.pop();
    });
  }

  List<Standing> get _standings => computeStandings(toSwissPlayers(_players), [
    for (final m in _matches) m.toSwiss(),
  ]);

  List<Widget> _running(Tournament t) {
    return [
      _tabs(),
      if (_tab == 0)
        ..._roundTab(t)
      else
        StandingsTable(standings: _standings, myUid: _uid),
    ];
  }

  Widget _tabs() {
    Widget tab(int index, String key) {
      final selected = _tab == index;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => setState(() => _tab = index),
            child: Container(
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? const Color(0xFF8347E6) : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                translate(key),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: selected ? Colors.white : TColors.muted,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: DeckColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: DeckColors.ink, width: 2),
      ),
      child: Row(
        children: [
          tab(0, 'TOURNAMENT.TAB_ROUND'),
          tab(1, 'TOURNAMENT.TAB_STANDINGS'),
        ],
      ),
    );
  }

  List<TournamentMatch> get _currentMatches {
    final round = _tournament?.currentRound ?? 0;
    return _matches.where((m) => m.round == round).toList()
      ..sort((a, b) => a.table.compareTo(b.table));
  }

  List<Widget> _roundTab(Tournament t) {
    final matches = _currentMatches;
    final mine = matches.where((m) => m.involves(_uid)).toList();
    final others = matches.where((m) => !mine.contains(m)).toList();
    final confirmed = matches.where((m) => m.isConfirmed).length;
    final me = _me;
    final last = t.currentRound >= t.rounds;
    return [
      if (_isOwner && matches.isNotEmpty) _progress(confirmed, matches.length),
      for (final m in mine) _matchCard(t, m, mine: true),
      if (me != null && mine.isEmpty && !me.dropped)
        Text(
          translate('TOURNAMENT.NO_TABLE'),
          style: const TextStyle(color: TColors.muted),
        ),
      if (others.isNotEmpty)
        Text(
          translate(
            mine.isEmpty ? 'TOURNAMENT.TABLES' : 'TOURNAMENT.OTHER_TABLES',
          ),
          style: titleStyle(18),
        ),
      for (final m in others) _matchCard(t, m),
      if (_isOwner) ...[
        TButton(
          label: translate(
            last ? 'TOURNAMENT.FINISH_TOURNAMENT' : 'TOURNAMENT.CLOSE_ROUND',
          ),
          loading: _busy,
          onPressed:
              matches.isNotEmpty && confirmed == matches.length
                  ? () => _run(() => _service.closeRound(t.code))
                  : null,
        ),
        if (last || confirmed < matches.length)
          Text(
            translate(
              last ? 'TOURNAMENT.CLOSE_NOTE_LAST' : 'TOURNAMENT.CLOSE_NOTE',
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: TColors.muted),
          ),
      ] else
        Text(
          translate('TOURNAMENT.PLAYER_NOTE'),
          style: const TextStyle(fontSize: 13, color: TColors.muted),
        ),
      if (me != null && !me.dropped)
        TLinkButton(
          label: translate('TOURNAMENT.DROP'),
          color: TColors.red,
          onPressed: _busy ? null : () => _drop(t, me),
        ),
    ];
  }

  Widget _progress(int done, int total) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                translate(
                  'TOURNAMENT.PROGRESS',
                  namedArgs: {'done': '$done', 'total': '$total'},
                ),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            if (done < total)
              Text(
                translate(
                  'TOURNAMENT.MISSING',
                  namedArgs: {'n': '${total - done}'},
                ),
                style: const TextStyle(color: TColors.muted),
              ),
          ],
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: total == 0 ? 0 : done / total,
            minHeight: 8,
            backgroundColor: const Color(0xFF34313F),
            color: TColors.primary,
          ),
        ),
      ],
    );
  }

  Future<void> _drop(Tournament t, TournamentPlayer me) async {
    final ok = await _ask(
      'TOURNAMENT.DROP_TITLE',
      'TOURNAMENT.DROP_TEXT',
      'TOURNAMENT.DROP_CONFIRM',
    );
    if (!ok || !mounted) return;
    await _run(() => _service.drop(t.code, me.id));
  }

  Widget _matchCard(Tournament t, TournamentMatch m, {bool mine = false}) {
    final a = _player(m.a);
    final b = _player(m.b);
    return MatchCard(
      match: m,
      playerA: a,
      playerB: b,
      sealed: t.sealed,
      mine: mine,
      note: m.isDisputed ? translate('TOURNAMENT.DISPUTED_NOTE') : null,
      actions: m.isBye ? const [] : _actions(t, m, a, b),
    );
  }

  List<Widget> _actions(
    Tournament t,
    TournamentMatch m,
    TournamentPlayer? a,
    TournamentPlayer? b,
  ) {
    final nameA = a?.name ?? '?';
    final nameB = b?.name ?? '?';

    Future<void> openReport({required bool organizer}) async {
      final result = await showReportSheet(
        context,
        nameA: nameA,
        nameB: nameB,
        initial:
            m.winner.isEmpty ? null : ReportResult(m.winner, m.keysA, m.keysB),
      );
      if (result == null || !mounted) return;
      await _run(
        () =>
            organizer
                ? _service.decide(
                  t.code,
                  m,
                  winner: result.winner,
                  keysA: result.keysA,
                  keysB: result.keysB,
                )
                : _service.report(
                  t.code,
                  m,
                  winner: result.winner,
                  keysA: result.keysA,
                  keysB: result.keysB,
                ),
      );
    }

    if (_isOwner) {
      if (m.isConfirmed) {
        return [
          TLinkButton(
            label: translate('TOURNAMENT.CORRECT'),
            onPressed: _busy ? null : () => openReport(organizer: true),
          ),
        ];
      }
      return [
        Row(
          spacing: 10,
          children: [
            if (m.isReported)
              Expanded(
                child: TButton(
                  label: translate('TOURNAMENT.CONFIRM'),
                  onPressed:
                      _busy
                          ? null
                          : () => _run(() => _service.confirm(t.code, m)),
                ),
              ),
            Expanded(
              child: TButton(
                label: translate(
                  m.isDisputed
                      ? 'TOURNAMENT.DECIDE'
                      : m.isReported
                      ? 'TOURNAMENT.CORRECT'
                      : 'TOURNAMENT.REPORT_BY_ORGANIZER',
                ),
                primary: !m.isReported,
                onPressed: _busy ? null : () => openReport(organizer: true),
              ),
            ),
          ],
        ),
      ];
    }

    if (!m.involves(_uid)) return const [];

    final iReported = m.reportedBy == _uid;
    if (m.isPending) {
      return [
        TButton(
          label: translate('TOURNAMENT.REPORT_ACTION'),
          icon: Icons.edit_note,
          onPressed: _busy ? null : () => openReport(organizer: false),
        ),
      ];
    }
    if (m.isReported && iReported) {
      return [
        Text(
          translate('TOURNAMENT.WAITING_CONFIRM'),
          style: const TextStyle(fontSize: 13, color: TColors.gold),
        ),
        TLinkButton(
          label: translate('TOURNAMENT.CORRECT'),
          onPressed: _busy ? null : () => openReport(organizer: false),
        ),
      ];
    }
    if (m.isReported) {
      final reporter = _player(m.reportedBy == m.aUid ? m.a : m.b);
      return [
        Text(
          translate(
            'TOURNAMENT.CONFIRM_QUESTION',
            namedArgs: {'name': reporter?.name ?? ''},
          ),
          style: const TextStyle(fontSize: 14),
        ),
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: TButton(
                label: translate('TOURNAMENT.DISPUTE'),
                danger: true,
                onPressed:
                    _busy
                        ? null
                        : () => _run(() => _service.dispute(t.code, m)),
              ),
            ),
            Expanded(
              child: TButton(
                label: translate('TOURNAMENT.CONFIRM'),
                onPressed:
                    _busy
                        ? null
                        : () => _run(() => _service.confirm(t.code, m)),
              ),
            ),
          ],
        ),
      ];
    }
    return const [];
  }

  List<Widget> _finished(Tournament t) {
    final standings = _standings;
    final accounts = _players.where((p) => p.hasAccount).length;
    final myPoints = _uid == null ? null : t.awards[_uid];
    final me = _me;
    int? myPlace;
    for (final s in standings) {
      if (me != null && s.player.id == me.id) myPlace = s.rank;
    }
    return [
      if (t.sealed && me != null && me.hasAccount && myPlace != null)
        me.hasDeck
            ? SealedLinkedCard(
              player: me,
              place: myPlace,
              onChange: () => _scanSealed(t, myPlace!, false),
            )
            : SealedPendingCard(
              onScan: () => _scanSealed(t, myPlace!, false),
              onManual: () => _scanSealed(t, myPlace!, true),
            ),
      _podium(standings, t.awards),
      if (myPoints != null) _myPoints(myPoints),
      TCard(
        shadow: false,
        child: Text(
          t.awards.isNotEmpty
              ? translate(
                'TOURNAMENT.FINAL_POINTS_NOTE',
                namedArgs: {'accounts': '$accounts'},
              )
              : translate(
                accounts < 4
                    ? 'TOURNAMENT.FINAL_NO_POINTS_ACCOUNTS'
                    : 'TOURNAMENT.FINAL_NO_POINTS_ROUNDS',
              ),
          style: const TextStyle(fontSize: 13, color: TColors.muted),
        ),
      ),
      StandingsTable(standings: standings, awards: t.awards, myUid: _uid),
      if (t.sealed)
        SealedDecksSection(
          standings: standings,
          players: _players,
          myUid: _uid,
          thumbs: _thumbs,
        ),
    ];
  }

  void _scanSealed(Tournament t, int place, bool manual) {
    Navigator.pushNamed(
      context,
      '/camera',
      arguments: SealedScanArgs(
        code: t.code,
        name: t.name,
        place: place,
        openManual: manual,
      ),
    );
  }

  Widget _myPoints(int points) {
    return TCard(
      borderColor: const Color(0xFF7A5F1E),
      child: Row(
        spacing: 12,
        children: [
          const Icon(Icons.emoji_events, color: TColors.gold, size: 32),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  translate('TOURNAMENT.YOU_WON', namedArgs: {'n': '$points'}),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  translate('TOURNAMENT.BADGE_UPDATED'),
                  style: const TextStyle(fontSize: 13, color: TColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _podium(List<Standing> standings, Map<String, int> awards) {
    Widget place(int index, double height, Color color) {
      if (index >= standings.length) return const Expanded(child: SizedBox());
      final s = standings[index];
      final points = awards[s.player.uid];
      return Expanded(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          spacing: 4,
          children: [
            ProfileAvatar(
              name: s.player.name,
              image: _thumbs[s.player.uid],
              size: index == 0 ? 64 : 52,
            ),
            Text(
              s.player.name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            if (points != null)
              Text(
                translate(
                  'TOURNAMENT.POINTS_SHORT',
                  namedArgs: {'n': '$points'},
                ),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: TColors.gold,
                ),
              ),
            Container(
              height: height,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12),
                ),
              ),
              child: Text(
                translate('TOURNAMENT.PLACE_${index + 1}'),
                style: GoogleFonts.cinzel(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: TColors.bg,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 8,
      children: [
        place(1, 90, const Color(0xFFD9D7E3)),
        place(0, 130, const Color(0xFFF7C548)),
        place(2, 70, const Color(0xFFC98A52)),
      ],
    );
  }
}
