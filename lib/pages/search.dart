import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:forgebase/components/background.dart';
import 'package:forgebase/components/badge_icon.dart';
import 'package:forgebase/components/card.dart';
import 'package:forgebase/components/profile_header.dart';
import 'package:forgebase/utils/_firebase_collections.dart';
import 'package:forgebase/utils/badges.dart';
import 'package:forgebase/utils/deck_format.dart';
import 'package:forgebase/utils/navigation.dart';
import 'package:forgebase/utils/translate.dart';

enum _Mode { accounts, decks }

enum _Status { initial, loading, ready, error }

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  static const _accent = Color(0xFFB692F6);
  static const _muted = Color(0xFFC4BFD6);

  final FirebaseColletion database = FirebaseColletion();
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  int _requestId = 0;
  _Mode _mode = _Mode.accounts;
  _Status _status = _Status.initial;
  List<PublicProfile> _accounts = [];
  List<Map<String, dynamic>> _decks = [];
  Future<List<Map<String, dynamic>>>? _allDecks;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _fetchDecks() async {
    final snapshot = await FirebaseFirestore.instance.collection('decks').get();
    return snapshot.docs.map((doc) => doc.data()).toList();
  }

  void _onChanged(String text) {
    _debounce?.cancel();
    if (text.trim().isEmpty) {
      _requestId++;
      setState(() => _status = _Status.initial);
      return;
    }
    setState(() {});
    _debounce = Timer(const Duration(milliseconds: 500), _run);
  }

  void _clear() {
    _debounce?.cancel();
    _controller.clear();
    _requestId++;
    setState(() => _status = _Status.initial);
  }

  void _setMode(_Mode mode) {
    if (mode == _mode) return;
    _debounce?.cancel();
    setState(() => _mode = mode);
    _run();
  }

  Future<void> _run() async {
    _debounce?.cancel();
    final term = _controller.text.trim();
    final id = ++_requestId;
    if (term.isEmpty) {
      setState(() => _status = _Status.initial);
      return;
    }

    final mode = _mode;
    setState(() => _status = _Status.loading);
    try {
      if (mode == _Mode.accounts) {
        final accounts = await database.searchProfiles(term);
        if (!mounted || id != _requestId) return;
        setState(() {
          _accounts = accounts;
          _status = _Status.ready;
        });
      } else {
        final all = await (_allDecks ??= _fetchDecks());
        if (!mounted || id != _requestId) return;
        final lower = term.toLowerCase();
        final decks =
            all
                .where(
                  (deck) =>
                      '${deck['name'] ?? ''}'.toLowerCase().contains(lower),
                )
                .toList()
              ..sort(
                (a, b) => numField(b, 'sas').compareTo(numField(a, 'sas')),
              );
        setState(() {
          _decks = decks;
          _status = _Status.ready;
        });
      }
    } catch (_) {
      if (mode == _Mode.decks) _allDecks = null;
      if (!mounted || id != _requestId) return;
      setState(() => _status = _Status.error);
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
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Column(
                    spacing: 14,
                    children: [_searchField(), _modeSwitch()],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(child: _results()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _searchField() {
    final accounts = _mode == _Mode.accounts;
    return Row(
      spacing: 4,
      children: [
        IconButton(
          tooltip: translate('COMMON.BACK'),
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.maybePop(context),
        ),
        Expanded(
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.only(left: 14, right: 2),
            decoration: BoxDecoration(
              color: DeckColors.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _accent, width: 1.5),
            ),
            child: Row(
              spacing: 8,
              children: [
                const Icon(Icons.search, size: 18, color: _accent),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    autofocus: true,
                    textInputAction: TextInputAction.search,
                    onChanged: _onChanged,
                    onSubmitted: (_) => _run(),
                    style: const TextStyle(fontSize: 16),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      hintText: translate(
                        accounts ? 'SEARCH.HINT_ACCOUNTS' : 'SEARCH.HINT_DECKS',
                      ),
                    ),
                  ),
                ),
                if (_controller.text.isNotEmpty)
                  IconButton(
                    tooltip: translate('SEARCH.CLEAR'),
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    icon: const Icon(Icons.close, size: 18, color: _muted),
                    onPressed: _clear,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _modeSwitch() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: DeckColors.surfaceSunken,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF3E3A4E)),
      ),
      child: Row(
        spacing: 4,
        children: [
          Expanded(
            child: _modeButton(
              _Mode.accounts,
              Icons.person_outline,
              'SEARCH.TAB_ACCOUNTS',
            ),
          ),
          Expanded(
            child: _modeButton(
              _Mode.decks,
              Icons.style_outlined,
              'SEARCH.TAB_DECKS',
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeButton(_Mode mode, IconData icon, String labelKey) {
    final selected = _mode == mode;
    final color = selected ? Colors.white : _muted;
    return Semantics(
      button: true,
      selected: selected,
      excludeSemantics: true,
      label: translate(labelKey),
      onTap: () => _setMode(mode),
      child: Material(
        color: selected ? const Color(0xFF8347E6) : Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _setMode(mode),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 8,
              children: [
                Icon(icon, size: 18, color: color),
                Flexible(
                  child: Text(
                    translate(labelKey),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _centered(Widget child) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: child,
      ),
    );
  }

  Widget _messageText(String key) {
    return Text(
      translate(key),
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 15, color: DeckColors.textMuted),
    );
  }

  Widget _results() {
    switch (_status) {
      case _Status.initial:
        return _centered(
          _messageText(
            _mode == _Mode.accounts
                ? 'SEARCH.INITIAL_ACCOUNTS'
                : 'SEARCH.INITIAL_DECKS',
          ),
        );
      case _Status.loading:
        return const Center(child: CircularProgressIndicator());
      case _Status.error:
        return _centered(
          Column(
            spacing: 16,
            children: [
              _messageText('SEARCH.ERROR'),
              ElevatedButton(
                onPressed: _run,
                style: ElevatedButton.styleFrom(minimumSize: const Size(0, 48)),
                child: Text(translate('SEARCH.RETRY')),
              ),
            ],
          ),
        );
      case _Status.ready:
        if (_mode == _Mode.accounts) {
          if (_accounts.isEmpty) return _centered(_messageText('SEARCH.EMPTY'));
          return ListView.builder(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            itemCount: _accounts.length,
            itemBuilder: (context, index) => _accountRow(_accounts[index]),
          );
        }
        if (_decks.isEmpty) return _centered(_messageText('SEARCH.EMPTY'));
        return ListView.builder(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            8,
            0,
            8,
            MediaQuery.of(context).padding.bottom + 16,
          ),
          itemExtent: CardWidget.extent,
          itemCount: _decks.length,
          itemBuilder: (context, index) => CardWidget(data: _decks[index]),
        );
    }
  }

  Widget _accountRow(PublicProfile profile) {
    final featured = featuredBadge(profile.stats, profile.featuredId);
    final count = profile.deckCount;

    return InkWell(
      onTap: () => openPlayer(context, profile.uid),
      child: Container(
        constraints: const BoxConstraints(minHeight: 68),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFF34313F))),
        ),
        child: Row(
          spacing: 12,
          children: [
            ProfileAvatar(name: profile.name, image: profile.thumb, size: 48),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    profile.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    translate(
                      count == 1
                          ? 'SEARCH.DECK_COUNT_ONE'
                          : 'SEARCH.DECK_COUNT_OTHER',
                      namedArgs: {'count': '$count'},
                    ),
                    style: const TextStyle(
                      fontSize: 13,
                      color: DeckColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (featured != null)
              BadgeIcon(badge: featured, tier: profile.stats.tier(featured)),
          ],
        ),
      ),
    );
  }
}
