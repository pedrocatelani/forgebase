import 'dart:async';

import 'package:flutter/material.dart';
import 'package:forgebase/theme/forge_theme.dart';
import 'package:forgebase/components/background.dart';
import 'package:forgebase/components/profile_header.dart';
import 'package:forgebase/components/tournament_widgets.dart';
import 'package:forgebase/utils/_firebase_collections.dart';
import 'package:forgebase/utils/tournaments.dart';
import 'package:forgebase/utils/translate.dart';

class TournamentAddPlayerPage extends StatefulWidget {
  const TournamentAddPlayerPage({super.key});

  @override
  State<TournamentAddPlayerPage> createState() =>
      _TournamentAddPlayerPageState();
}

class _TournamentAddPlayerPageState extends State<TournamentAddPlayerPage> {
  final TournamentService _service = TournamentService();
  final FirebaseColletion _database = FirebaseColletion();
  final _search = TextEditingController();
  final _guest = TextEditingController();

  String _code = '';
  bool _started = false;
  Timer? _debounce;
  Set<String> _present = {};
  List<PublicProfile>? _results;
  bool _searching = false;
  bool _searchFailed = false;
  bool _busy = false;
  int _token = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final args = ModalRoute.of(context)?.settings.arguments;
    _code = args is Map ? '${args['code'] ?? ''}' : '';
    _loadPresent();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _guest.dispose();
    super.dispose();
  }

  Future<void> _loadPresent() async {
    try {
      final players = await _service.getPlayers(_code);
      if (!mounted) return;
      setState(() => _present = {for (final p in players) p.uid}..remove(''));
    } catch (_) {}
  }

  void _onSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 400),
      () => _runSearch(value),
    );
    if (value.trim().isEmpty) {
      setState(() => _results = null);
    }
  }

  Future<void> _runSearch(String value) async {
    if (value.trim().isEmpty) return;
    final token = ++_token;
    setState(() {
      _searching = true;
      _searchFailed = false;
    });
    try {
      final results = await _database.searchProfiles(value);
      if (!mounted || token != _token) return;
      setState(() {
        _results = results;
        _searching = false;
      });
    } catch (_) {
      if (mounted && token == _token) {
        setState(() {
          _searching = false;
          _searchFailed = true;
        });
      }
    }
  }

  Future<void> _addAccount(PublicProfile profile) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _service.addAccountPlayer(
        _code,
        uid: profile.uid,
        name: profile.name,
      );
      if (!mounted) return;
      setState(() => _present = {..._present, profile.uid});
      showTournamentSnack(
        context,
        translate('TOURNAMENT.PLAYER_ADDED', namedArgs: {'name': profile.name}),
      );
    } catch (error) {
      if (mounted) showTournamentSnack(context, tournamentError(error));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _addGuest() async {
    final name = _guest.text.trim();
    if (name.isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      await _service.addGuest(_code, name);
      if (!mounted) return;
      _guest.clear();
      showTournamentSnack(
        context,
        translate('TOURNAMENT.PLAYER_ADDED', namedArgs: {'name': name}),
      );
    } catch (error) {
      if (mounted) showTournamentSnack(context, tournamentError(error));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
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
                            translate('TOURNAMENT.ADD_PLAYER_TITLE'),
                            style: titleStyle(20, context.fb.title),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: TabBar(
                      indicator: BoxDecoration(
                        color: context.fb.strong,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      indicatorSize: TabBarIndicatorSize.tab,
                      dividerColor: Colors.transparent,
                      labelColor: Colors.white,
                      unselectedLabelColor: context.fb.muted,
                      labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                      tabs: [
                        Tab(text: translate('TOURNAMENT.TAB_ACCOUNT')),
                        Tab(text: translate('TOURNAMENT.TAB_GUEST')),
                      ],
                    ),
                  ),
                  Expanded(
                    child: TabBarView(children: [_accountTab(), _guestTab()]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _accountTab() {
    final results = _results;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        TextField(
          controller: _search,
          onChanged: _onSearch,
          decoration: tFieldDecoration(
            context,
            hint: translate('TOURNAMENT.SEARCH_ACCOUNT'),
          ).copyWith(prefixIcon: Icon(Icons.search, color: context.fb.primary)),
        ),
        const SizedBox(height: 12),
        if (_searching)
          const Center(child: CircularProgressIndicator())
        else if (_searchFailed)
          Text(
            translate('TOURNAMENT.ERROR_LOAD'),
            style: const TextStyle(color: TColors.red),
          )
        else if (results == null)
          Text(
            translate('TOURNAMENT.SEARCH_ACCOUNT_HINT'),
            style: TextStyle(color: context.fb.muted),
          )
        else if (results.isEmpty)
          Text(
            translate('TOURNAMENT.SEARCH_EMPTY'),
            style: TextStyle(color: context.fb.muted),
          )
        else
          for (final profile in results) _profileRow(profile),
      ],
    );
  }

  Widget _profileRow(PublicProfile profile) {
    final present = _present.contains(profile.uid);
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.fb.divider)),
      ),
      child: Row(
        spacing: 12,
        children: [
          ProfileAvatar(name: profile.name, image: profile.thumb, size: 40),
          Expanded(
            child: Text(
              profile.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          if (present)
            Text(
              translate('TOURNAMENT.ALREADY_IN'),
              style: TextStyle(fontSize: 13, color: context.fb.muted),
            )
          else
            TextButton.icon(
              onPressed: _busy ? null : () => _addAccount(profile),
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                backgroundColor: context.fb.btn,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.add, size: 18),
              label: Text(translate('COMMON.ADD')),
            ),
        ],
      ),
    );
  }

  Widget _guestTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(
              translate('TOURNAMENT.GUEST_HINT'),
              style: TextStyle(color: context.fb.muted),
            ),
            TextField(
              controller: _guest,
              maxLength: 100,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
              decoration: tFieldDecoration(
                context,
                hint: translate('TOURNAMENT.GUEST_NAME'),
              ),
            ),
            TButton(
              label: translate('TOURNAMENT.GUEST_ADD'),
              icon: Icons.person_add_alt,
              loading: _busy,
              onPressed: _guest.text.trim().isEmpty ? null : _addGuest,
            ),
          ],
        ),
      ],
    );
  }
}
