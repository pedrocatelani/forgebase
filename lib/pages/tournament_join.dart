import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:forgebase/theme/forge_theme.dart';
import 'package:forgebase/components/background.dart';
import 'package:forgebase/components/deck_picker_sheet.dart';
import 'package:forgebase/components/fee_card.dart';
import 'package:forgebase/components/tournament_widgets.dart';
import 'package:forgebase/utils/deck_format.dart';
import 'package:forgebase/utils/tournaments.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:google_fonts/google_fonts.dart';

enum _Lookup { idle, loading, notFound, error, found }

class TournamentJoinPage extends StatefulWidget {
  const TournamentJoinPage({super.key});

  @override
  State<TournamentJoinPage> createState() => _TournamentJoinPageState();
}

class _TournamentJoinPageState extends State<TournamentJoinPage> {
  final TournamentService _service = TournamentService();
  final _code = TextEditingController();
  final String? _uid = FirebaseAuth.instance.currentUser?.uid;

  _Lookup _lookup = _Lookup.idle;
  Tournament? _tournament;
  Map<String, dynamic>? _deck;
  bool _joining = false;
  int _token = 0;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    final code = normalizeTournamentCode(value);
    if (code != value) {
      _code.value = TextEditingValue(
        text: code,
        selection: TextSelection.collapsed(offset: code.length),
      );
    }
    if (code.length == tournamentCodeLength) {
      _find(code);
    } else {
      _token++;
      setState(() {
        _lookup = _Lookup.idle;
        _tournament = null;
      });
    }
  }

  Future<void> _find(String code) async {
    final token = ++_token;
    setState(() => _lookup = _Lookup.loading);
    if (!isValidTournamentCode(code)) {
      setState(() => _lookup = _Lookup.notFound);
      return;
    }
    try {
      final t = await _service.getTournament(code);
      if (!mounted || token != _token) return;
      setState(() {
        _tournament = t;
        _lookup = t == null ? _Lookup.notFound : _Lookup.found;
      });
    } catch (_) {
      if (mounted && token == _token) setState(() => _lookup = _Lookup.error);
    }
  }

  Future<void> _pickDeck() async {
    final pick = await showDeckPicker(
      context,
      selectedId: '${_deck?['vaulId'] ?? ''}',
    );
    if (pick == null || !mounted) return;
    setState(() => _deck = pick.deck);
  }

  void _openTournament() {
    Navigator.pop(context, _tournament!.code);
  }

  Future<void> _join() async {
    final t = _tournament;
    if (t == null || _joining) return;
    setState(() => _joining = true);
    try {
      await _service.join(t, deck: _deck);
      if (mounted) _openTournament();
    } catch (error) {
      if (mounted) {
        setState(() => _joining = false);
        showTournamentSnack(context, tournamentError(error));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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
                        child: Text(
                          translate('TOURNAMENT.JOIN_TITLE'),
                          style: titleStyle(20, context.fb.title),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 16,
                        children: [
                          Text(
                            translate('TOURNAMENT.JOIN_CODE_LABEL'),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: context.fb.muted,
                            ),
                          ),
                          TextField(
                            controller: _code,
                            maxLength: tournamentCodeLength,
                            textAlign: TextAlign.center,
                            textCapitalization: TextCapitalization.characters,
                            autocorrect: false,
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp('[A-Za-z0-9]'),
                              ),
                            ],
                            onChanged: _onChanged,
                            style: GoogleFonts.cinzel(
                              fontSize: 30,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 8,
                              color: TColors.gold,
                            ),
                            decoration: tFieldDecoration(
                              context,
                              hint: 'ABCDE',
                            ).copyWith(
                              hintStyle: GoogleFonts.cinzel(
                                fontSize: 30,
                                letterSpacing: 8,
                                color: context.fb.divider,
                              ),
                            ),
                          ),
                          ..._body(),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _body() {
    switch (_lookup) {
      case _Lookup.idle:
        return [
          Text(
            translate('TOURNAMENT.JOIN_HINT'),
            style: TextStyle(color: context.fb.muted),
          ),
        ];
      case _Lookup.loading:
        return const [Center(child: CircularProgressIndicator())];
      case _Lookup.notFound:
        return [_message(translate('TOURNAMENT.ERROR_INVALID_CODE'))];
      case _Lookup.error:
        return [
          _message(translate('TOURNAMENT.ERROR_LOAD')),
          TLinkButton(
            label: translate('TOURNAMENT.RETRY'),
            onPressed: () => _find(_code.text),
          ),
        ];
      case _Lookup.found:
        return _found(_tournament!);
    }
  }

  Widget _message(String text) {
    return Semantics(
      liveRegion: true,
      child: Row(
        spacing: 8,
        children: [
          const Icon(Icons.error_outline, color: TColors.red, size: 20),
          Expanded(
            child: Text(text, style: const TextStyle(color: TColors.red)),
          ),
        ],
      ),
    );
  }

  List<Widget> _found(Tournament t) {
    final joined = _uid != null && t.playerUids.contains(_uid);
    final details = [
      translate('TOURNAMENT.ORGANIZED_BY', namedArgs: {'name': t.ownerName}),
      if (t.date != null) formatShortDate(context, t.date!),
      translate('TOURNAMENT.ROUNDS_COUNT', namedArgs: {'n': '${t.rounds}'}),
    ].join(' · ');
    return [
      TCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Text(t.name, style: titleStyle(18, context.fb.title)),
            Text(
              details,
              style: TextStyle(fontSize: 13, color: context.fb.muted),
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
      ),
      if (t.hasFee) FeeCard(fee: t.fee!, pixKey: t.pixKey),
      if (!t.isOpen)
        _message(translate('TOURNAMENT.JOIN_CLOSED'))
      else if (joined)
        TButton(
          label: translate('TOURNAMENT.OPEN_TOURNAMENT'),
          onPressed: _openTournament,
        )
      else ...[
        if (t.sealed)
          TCard(
            shadow: false,
            child: Text(
              translate('TOURNAMENT.SEALED_NOTICE'),
              style: const TextStyle(fontSize: 14),
            ),
          )
        else
          _deckField(),
        TButton(
          label: translate('TOURNAMENT.JOIN_ACTION'),
          loading: _joining,
          onPressed: _join,
        ),
      ],
    ];
  }

  Widget _deckField() {
    final deck = _deck;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Text(
          translate('TOURNAMENT.YOUR_DECK_OPTIONAL'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        Text(
          translate('TOURNAMENT.YOUR_DECK_HINT'),
          style: TextStyle(fontSize: 13, color: context.fb.muted),
        ),
        TCard(
          shadow: false,
          borderColor: context.fb.primary,
          padding: const EdgeInsets.all(10),
          child: Row(
            spacing: 12,
            children: [
              if (deck != null)
                SasMedallion(
                  sas: deck['sas'] is num ? deck['sas'] as num : 0,
                  size: 44,
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      deck == null
                          ? translate('TOURNAMENT.NO_DECK')
                          : '${deck['name'] ?? ''}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    if (deck != null)
                      Text(
                        formatExpansion('${deck['expansion'] ?? ''}'),
                        style: TextStyle(fontSize: 12, color: context.fb.muted),
                      ),
                  ],
                ),
              ),
              TextButton(
                onPressed: _pickDeck,
                style: TextButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  backgroundColor: context.fb.btn,
                  foregroundColor: context.fb.text,
                ),
                child: Text(
                  translate(
                    deck == null ? 'TOURNAMENT.PICK' : 'TOURNAMENT.CHANGE',
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
