import 'dart:async';
import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:forgebase/components/background.dart';
import 'package:forgebase/components/card.dart';
import 'package:forgebase/components/crystal_nav_bar.dart';
import 'package:forgebase/components/dashed_border.dart';
import 'package:forgebase/components/dok_sync.dart';
import 'package:forgebase/components/forgebase_action_icon_button.dart';
import 'package:forgebase/components/profile_header.dart';
import 'package:forgebase/components/sort_bar.dart';
import 'package:forgebase/theme/forge_theme.dart';
import 'package:forgebase/utils/_firebase_collections.dart';
import 'package:forgebase/utils/badges.dart';
import 'package:forgebase/utils/navigation.dart';
import 'package:forgebase/utils/star_aember_service.dart';
import 'package:forgebase/utils/tournaments.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:forgebase/components/search_dialog.dart';

class UserPage extends StatefulWidget {
  const UserPage({super.key});

  @override
  State<UserPage> createState() => _UserPageState();
}

class _UserPageState extends State<UserPage> {
  Color get _accent => context.fb.primary;

  final FirebaseColletion database = FirebaseColletion();
  final User? user = FirebaseAuth.instance.currentUser;

  String? orderBy = 'sas';
  bool desc = true;
  Stream<QuerySnapshot<Map<String, dynamic>>>? stream;
  BadgeStats _stats = const BadgeStats(deckCount: 0, sasTop5: 0);
  int _tournamentPoints = 0;
  bool _decksLoaded = false;
  String _featuredId = '';
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? decksCounter;
  StreamSubscription<PublicProfile?>? _profileSub;
  Uint8List? _imageBytes;
  bool _ownerNameSynced = false;
  bool _isSyncing = false;
  String? _syncProgress;

  late final SearchHelper searchHelper;

  @override
  void initState() {
    super.initState();
    searchHelper = SearchHelper(
      onSearchChanged: () {
        setState(() {});
      },
    );
    buildImage();
    _loadTournamentPoints();
    StarAemberService().applyProfileTheme().catchError((_) {});
    stream = FirebaseFirestore.instance
        .collection('decks')
        .where('user_email', isEqualTo: user!.email)
        .snapshots(includeMetadataChanges: true);

    decksCounter = stream!.listen((snapshot) {
      if (!mounted) return;
      setState(() {
        _decksLoaded = true;
        _stats = BadgeStats.fromDecks(
          snapshot.docs.map((doc) => doc.data()),
          tournamentPoints: _tournamentPoints,
        );
      });
      if (!_ownerNameSynced && !snapshot.metadata.isFromCache) {
        _ownerNameSynced = true;
        final name = user!.displayName ?? '';
        database
            .syncOwnerName(user!.email!, name, docs: snapshot.docs)
            .catchError((_) {});
        database
            .syncProfile(name: name, docs: snapshot.docs)
            .catchError((_) {});
      }
    });

    _profileSub = database.profileStream(user!.uid).listen((profile) {
      if (!mounted) return;
      setState(() => _featuredId = profile?.featuredId ?? '');
    }, onError: (_) {});
  }

  @override
  void dispose() {
    searchHelper.dispose();
    decksCounter?.cancel();
    _profileSub?.cancel();
    super.dispose();
  }

  Future<void> _loadTournamentPoints() async {
    try {
      final points = await TournamentService().pointsOf(user!.uid);
      if (!mounted) return;
      setState(() {
        _tournamentPoints = points;
        _stats = BadgeStats(
          deckCount: _stats.deckCount,
          sasTop5: _stats.sasTop5,
          tournamentPoints: points,
        );
      });
    } catch (_) {}
  }

  void buildImage() async {
    final image = await database.getUserImage(user!.email!);
    if (!mounted) return;
    setState(() {
      _imageBytes = image;
    });
  }

  Future<void> _syncDecks() async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);
    await runDoKSync(
      context,
      onProgress: (progress) {
        if (!mounted) return;
        setState(() {
          _isSyncing = progress != null;
          _syncProgress = progress;
        });
      },
    );
    if (!mounted) return;
    database.syncProfile().catchError((_) {});
    _loadTournamentPoints();
  }

  Widget _emptyState() {
    return CustomPaint(
      painter: DashedBorderPainter(
        fill: context.fb.surface.withValues(alpha: 0.55),
        stroke: context.fb.divider,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
        child: Column(
          spacing: 12,
          children: [
            const _EmptyIllustration(),
            Text(
              translate('USER.EMPTY_TITLE'),
              textAlign: TextAlign.center,
              style: GoogleFonts.cinzel(fontSize: 18, color: context.fb.title),
            ),
            Text(
              translate('USER.EMPTY_TEXT'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: context.fb.muted),
            ),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: context.fb.ring[2],
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: _isSyncing ? null : _syncDecks,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 52),
                  backgroundColor: _accent,
                  foregroundColor: context.fb.onPrimary,
                  disabledBackgroundColor: _accent.withValues(alpha: 0.6),
                  disabledForegroundColor: context.fb.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 8,
                  children: [
                    if (_isSyncing)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      const Icon(Icons.sync_rounded),
                    Flexible(
                      child: Text(
                        _isSyncing
                            ? (_syncProgress ?? '')
                            : translate('USER.SYNC_DECKS'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pushNamed(context, '/camera'),
              style: TextButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                foregroundColor: context.fb.text,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 8,
                children: [
                  const Icon(Icons.qr_code_scanner),
                  Flexible(child: Text(translate('USER.EMPTY_SCAN'))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    NavTab _selectedTab = NavTab.user;
    stream = stream;

    void _onTapChange(int index) {
      setState(() {
        _selectedTab = NavTab.values[index];
      });

      Navigator.pushReplacementNamed(context, '/${NavTab.values[index].name}');
    }

    return SafeArea(
      child: Scaffold(
        body: Stack(
          children: [
            CustomBackground(),
            Positioned.fill(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: Column(
                  spacing: 16,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ProfileHeader(
                      name: user?.displayName ?? '',
                      image: _imageBytes,
                      stats: _stats,
                      featured: featuredBadge(_stats, _featuredId),
                      isOwner: _decksLoaded,
                      onBadgeTap:
                          () => openBadges(
                            context,
                            uid: user!.uid,
                            name: user?.displayName ?? '',
                            stats: _stats,
                            featured: featuredBadge(_stats, _featuredId),
                          ),
                      action: ElevatedButton.icon(
                        onPressed:
                            () => Navigator.pushReplacementNamed(
                              context,
                              '/edituser',
                            ),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          backgroundColor: context.fb.btn,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22),
                          ),
                        ),
                        icon: Icon(
                          Icons.edit_outlined,
                          size: 16,
                          color: _accent,
                        ),
                        label: Text(
                          translate('USER.EDIT_PROFILE'),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          translate('USER.MY_DECKS'),
                          style: GoogleFonts.cinzel(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: context.fb.title,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ForgebaseActionIconButton(
                              icon: Icons.qr_code_scanner,
                              tooltip: translate('SCANNER.ADD_DECK'),
                              onPressed:
                                  () => Navigator.pushNamed(context, '/camera'),
                            ),
                            IconButton(
                              tooltip: translate('USER.SYNC_DECKS'),
                              onPressed: _isSyncing ? null : _syncDecks,
                              icon:
                                  _isSyncing
                                      ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                      : const Icon(Icons.sync_rounded),
                            ),
                            IconButton(
                              tooltip: translate('HOME.SEARCH_DECKS'),
                              icon: Icon(Icons.search),
                              onPressed: () => searchHelper.openSearch(context),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (searchHelper.searchTerm.isNotEmpty)
                      Center(
                        child: Chip(
                          label: Text(searchHelper.searchTerm),
                          deleteIcon: Icon(Icons.close),
                          onDeleted: searchHelper.clearSearch,
                        ),
                      ),

                    SortBar(
                      orderBy: orderBy!,
                      desc: desc,
                      onOrderChanged: (v) => setState(() => orderBy = v),
                      onDescChanged: (v) => setState(() => desc = v),
                    ),

                    StreamBuilder(
                      stream: stream,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Text(
                            translate(
                              'USER.ERROR',
                              namedArgs: {'error': snapshot.error.toString()},
                            ),
                          );
                        }

                        if (!snapshot.hasData) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(16),
                              child: CircularProgressIndicator(),
                            ),
                          );
                        }

                        List decks = snapshot.data!.docs;

                        if (searchHelper.searchTerm.isNotEmpty) {
                          final termLowerCase =
                              searchHelper.searchTerm.toLowerCase();
                          decks =
                              decks.where((deck) {
                                final name =
                                    deck
                                        .data()['name']
                                        .toString()
                                        .toLowerCase();
                                return name.contains(termLowerCase);
                              }).toList();
                        }

                        if (decks.isEmpty && searchHelper.searchTerm.isEmpty) {
                          return _emptyState();
                        }

                        if (decks.isEmpty) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Text(translate('HOME.NO_DECKS_FOUND')),
                            ),
                          );
                        }

                        decks.sort((a, b) {
                          var itemA = a.data()[orderBy];
                          var itemB = b.data()[orderBy];

                          if (desc) {
                            return itemB.compareTo(itemA);
                          }

                          return itemA.compareTo(itemB);
                        });

                        List<Widget> widgets = [];

                        for (var deck in decks) {
                          widgets.add(CardWidget(data: deck.data()));
                        }

                        return Column(children: widgets);
                      },
                    ),
                    SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ],
        ),
        extendBody: true,
        bottomNavigationBar: ForgebaseCrystalNavigationBar(
          currentIndex: NavTab.values.indexOf(_selectedTab),
          onTap: _onTapChange,
        ),
      ),
    );
  }
}

class _EmptyIllustration extends StatelessWidget {
  const _EmptyIllustration();

  Widget _card(BuildContext context, Color color, double height, double angle) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        width: 62,
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: context.fb.ink, width: 2),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 132,
      height: 96,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 8,
            top: 8,
            child: _card(context, context.fb.btn, 80, -10 * pi / 180),
          ),
          Positioned(
            right: 8,
            top: 8,
            child: _card(context, context.fb.hdr, 80, 10 * pi / 180),
          ),
          Container(
            width: 62,
            height: 84,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: context.fb.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: context.fb.primary, width: 2),
              boxShadow: [
                BoxShadow(color: context.fb.shadow, offset: const Offset(0, 5)),
              ],
            ),
            child: Icon(
              Icons.sync_rounded,
              size: 30,
              color: context.fb.secondary,
            ),
          ),
        ],
      ),
    );
  }
}
