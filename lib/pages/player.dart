import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:forgebase/components/background.dart';
import 'package:forgebase/components/card.dart';
import 'package:forgebase/components/profile_header.dart';
import 'package:forgebase/components/search_dialog.dart';
import 'package:forgebase/components/sort_bar.dart';
import 'package:forgebase/pages/themes.dart';
import 'package:forgebase/theme/forge_theme.dart';
import 'package:forgebase/utils/_firebase_collections.dart';
import 'package:forgebase/utils/badges.dart';
import 'package:forgebase/utils/navigation.dart';
import 'package:forgebase/utils/tournaments.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:google_fonts/google_fonts.dart';

enum _LoadState { loading, error, notFound, ready }

class PlayerPage extends StatefulWidget {
  const PlayerPage({super.key});

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  final FirebaseColletion database = FirebaseColletion();
  late final SearchHelper searchHelper;

  String _uid = '';
  bool _started = false;
  _LoadState _state = _LoadState.loading;
  PublicProfile? _profile;
  List<Map<String, dynamic>> _decks = [];
  int _tournamentPoints = 0;
  ThemeData? _ownerTheme;
  String orderBy = 'sas';
  bool desc = true;

  @override
  void initState() {
    super.initState();
    searchHelper = SearchHelper(onSearchChanged: () => setState(() {}));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final args = ModalRoute.of(context)?.settings.arguments;
    _uid = args is Map ? '${args['uid'] ?? ''}' : '';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  @override
  void dispose() {
    searchHelper.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_uid.isEmpty) {
      setState(() => _state = _LoadState.notFound);
      return;
    }
    setState(() => _state = _LoadState.loading);
    try {
      final results = await Future.wait<Object?>([
        database.getProfile(_uid),
        TournamentService().pointsOf(_uid).catchError((_) => -1),
        FirebaseFirestore.instance
            .collection('decks')
            .where('owner_uid', isEqualTo: _uid)
            .get(),
      ]);
      if (!mounted) return;
      final profile = results[0] as PublicProfile?;
      final points = results[1] as int;
      final snapshot = results[2] as QuerySnapshot<Map<String, dynamic>>;
      setState(() {
        _profile = profile;
        _ownerTheme = profile == null ? null : buildTheme(profile.theme);
        _tournamentPoints =
            points >= 0 ? points : profile?.tournamentPoints ?? 0;
        _decks =
            snapshot.docs
                .map((doc) => doc.data())
                .where((deck) => (deck['user_email'] ?? '') != '')
                .toList();
        _state = profile == null ? _LoadState.notFound : _LoadState.ready;
      });
    } catch (_) {
      if (mounted) setState(() => _state = _LoadState.error);
    }
  }

  int _compare(Map<String, dynamic> a, Map<String, dynamic> b) {
    final x = a[orderBy];
    final y = b[orderBy];
    final result =
        x is num && y is num
            ? x.compareTo(y)
            : '${x ?? ''}'.toLowerCase().compareTo('${y ?? ''}'.toLowerCase());
    return desc ? -result : result;
  }

  Widget _themeChip(ForgeTheme fb, HouseTheme theme) {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 4, 12, 4),
      decoration: BoxDecoration(
        color: fb.primary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: fb.primary.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          ClipOval(
            child: Image.asset(
              theme.houseAsset!,
              width: 22,
              height: 22,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox(width: 22, height: 22),
            ),
          ),
          Text(
            translate(
              'PLAYER.THEME_CHIP',
              namedArgs: {'name': themeName(theme)},
            ),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: fb.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _backButton() {
    return IconButton(
      tooltip: translate('COMMON.BACK'),
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      icon: const Icon(Icons.arrow_back),
      onPressed: () => Navigator.maybePop(context),
    );
  }

  Widget _message(ForgeTheme fb, String key, {bool retry = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: _backButton(),
        ),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 16,
                children: [
                  Text(
                    translate(key),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: fb.muted),
                  ),
                  if (retry)
                    ElevatedButton(
                      onPressed: _load,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      child: Text(translate('PLAYER.RETRY')),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final owner = _ownerTheme;
    if (owner == null) return _scaffold(context);
    return Theme(data: owner, child: Builder(builder: _scaffold));
  }

  Widget _scaffold(BuildContext context) {
    final fb = context.fb;
    return Scaffold(
      body: Stack(
        children: [
          const CustomBackground(),
          SafeArea(
            child: switch (_state) {
              _LoadState.loading => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: _backButton(),
                  ),
                  const Expanded(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
              ),
              _LoadState.error => _message(fb, 'PLAYER.ERROR', retry: true),
              _LoadState.notFound => _message(fb, 'PLAYER.NOT_FOUND'),
              _LoadState.ready => _content(context),
            },
          ),
        ],
      ),
    );
  }

  Widget _content(BuildContext context) {
    final fb = context.fb;
    final profile = _profile!;
    final stats = BadgeStats.fromDecks(
      _decks,
      tournamentPoints: _tournamentPoints,
    );
    final featured = featuredBadge(stats, profile.featuredId);
    final term = searchHelper.searchTerm.trim().toLowerCase();

    final decks =
        _decks
            .where(
              (deck) =>
                  term.isEmpty ||
                  '${deck['name'] ?? ''}'.toLowerCase().contains(term),
            )
            .toList()
          ..sort(_compare);

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          sliver: SliverList.list(
            children: [
              Stack(
                children: [
                  ProfileHeader(
                    name: profile.name,
                    image: profile.thumb,
                    stats: stats,
                    featured: featured,
                    isOwner: false,
                    action:
                        profile.theme == HouseTheme.padrao
                            ? null
                            : _themeChip(fb, profile.theme),
                    onBadgeTap:
                        () => openBadges(
                          context,
                          uid: _uid,
                          name: profile.name,
                          stats: stats,
                          featured: featured,
                        ),
                  ),
                  Positioned(left: 0, top: 0, child: _backButton()),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      translate(
                        'PLAYER.DECKS_OF',
                        namedArgs: {'name': profile.name},
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cinzel(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: fb.title,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: translate(
                      'PLAYER.SEARCH_DECKS',
                      namedArgs: {'name': profile.name},
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    icon: const Icon(Icons.search),
                    onPressed: () => searchHelper.openSearch(context),
                  ),
                ],
              ),
              if (searchHelper.searchTerm.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Chip(
                      label: Text(
                        searchHelper.searchTerm,
                        overflow: TextOverflow.ellipsis,
                      ),
                      deleteIcon: const Icon(Icons.close),
                      deleteButtonTooltipMessage: translate('SEARCH.CLEAR'),
                      onDeleted: searchHelper.clearSearch,
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              SortBar(
                orderBy: orderBy,
                desc: desc,
                onOrderChanged: (v) => setState(() => orderBy = v),
                onDescChanged: (v) => setState(() => desc = v),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
        if (decks.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                translate(
                  _decks.isEmpty ? 'PLAYER.NO_DECKS' : 'HOME.NO_DECKS_FOUND',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(color: fb.muted),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            sliver: SliverFixedExtentList(
              itemExtent: CardWidget.extent,
              delegate: SliverChildBuilderDelegate(
                (context, index) => CardWidget(data: decks[index]),
                childCount: decks.length,
              ),
            ),
          ),
        SliverToBoxAdapter(
          child: SizedBox(height: MediaQuery.of(context).padding.bottom + 24),
        ),
      ],
    );
  }
}
