import 'dart:async';
import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:forgebase/components/background.dart';
import 'package:forgebase/components/card.dart';
import 'package:forgebase/components/crystal_nav_bar.dart';
import 'package:forgebase/components/dok_sync.dart';
import 'package:forgebase/components/forgebase_action_icon_button.dart';
import 'package:forgebase/components/sort_bar.dart';
import 'package:forgebase/utils/_firebase_collections.dart';
import 'package:forgebase/utils/deck_format.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:forgebase/components/search_dialog.dart';

enum _SelectedTab { home, user, settings }

class UserPage extends StatefulWidget {
  const UserPage({super.key});

  @override
  State<UserPage> createState() => _UserPageState();
}

class _UserPageState extends State<UserPage> {
  static const _accent = Color(0xFFB692F6);
  static const _border = Color(0xFF3E3A4E);
  static const _shadow = Color(0xFF15121C);

  final FirebaseColletion database = FirebaseColletion();
  final User? user = FirebaseAuth.instance.currentUser;

  String? orderBy = 'sas';
  bool desc = true;
  Stream? stream;
  String? decksQnt;
  StreamSubscription? decksCounter;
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
    stream =
        FirebaseFirestore.instance
            .collection('decks')
            .where('user_email', isEqualTo: user!.email)
            .snapshots();

    decksCounter = stream!.listen((snapshot) {
      decksQnt = snapshot.docs.length.toString();
      if (!_ownerNameSynced) {
        _ownerNameSynced = true;
        database
            .syncOwnerName(
              user!.email!,
              user!.displayName ?? '',
              docs: snapshot.docs,
            )
            .catchError((_) {});
      }
    });
  }

  @override
  void dispose() {
    searchHelper.dispose();
    decksCounter?.cancel();
    super.dispose();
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
  }

  String get _initials {
    final parts =
        (user?.displayName ?? '')
            .trim()
            .split(RegExp(r'\s+'))
            .where((p) => p.isNotEmpty)
            .toList();
    if (parts.isEmpty) return '?';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  Widget _avatar() {
    return Container(
      width: 100,
      height: 100,
      padding: const EdgeInsets.all(3),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF7C548), _accent, Color(0xFF5A3BA8)],
        ),
        boxShadow: [BoxShadow(color: _shadow, offset: Offset(0, 5))],
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: DeckColors.surface,
          border: Border.all(color: DeckColors.ink, width: 2),
          image:
              _imageBytes != null
                  ? DecorationImage(
                    image: MemoryImage(_imageBytes!),
                    fit: BoxFit.cover,
                  )
                  : null,
        ),
        alignment: Alignment.center,
        child:
            _imageBytes == null
                ? Text(
                  _initials,
                  style: GoogleFonts.cinzel(
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                    color: DeckColors.textTitle,
                  ),
                )
                : null,
      ),
    );
  }

  Widget _counter(
    String value,
    String labelKey,
    IconData icon,
    Color valueColor,
  ) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.cinzel(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            Icon(icon, size: 14, color: DeckColors.textMuted),
            Text(
              translate(labelKey),
              style: const TextStyle(fontSize: 13, color: DeckColors.textMuted),
            ),
          ],
        ),
      ],
    );
  }

  Widget _emptyState() {
    return CustomPaint(
      painter: _DashedBorderPainter(),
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
              style: GoogleFonts.cinzel(
                fontSize: 18,
                color: DeckColors.textTitle,
              ),
            ),
            Text(
              translate('USER.EMPTY_TEXT'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, color: Color(0xFFC9C2DE)),
            ),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [
                  BoxShadow(color: Color(0xFF5A3BA8), offset: Offset(0, 4)),
                ],
              ),
              child: ElevatedButton(
                onPressed: _isSyncing ? null : _syncDecks,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 52),
                  backgroundColor: _accent,
                  foregroundColor: const Color(0xFF1C1B22),
                  disabledBackgroundColor: _accent.withValues(alpha: 0.6),
                  disabledForegroundColor: const Color(0xFF1C1B22),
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
                foregroundColor: DeckColors.textPrimary,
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
    _SelectedTab _selectedTab = _SelectedTab.user;
    stream = stream;

    void _onTapChange(int index) {
      setState(() {
        _selectedTab = _SelectedTab.values[index];
      });

      Navigator.pushReplacementNamed(
        context,
        '/${_SelectedTab.values[index].name}',
      );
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
                    Center(child: _avatar()),
                    Center(
                      child: Text(
                        user?.displayName ?? '',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.cinzel(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          color: DeckColors.textTitle,
                        ),
                      ),
                    ),
                    Center(
                      child: ElevatedButton.icon(
                        onPressed:
                            () => Navigator.pushReplacementNamed(
                              context,
                              '/edituser',
                            ),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          backgroundColor: const Color(0xFF39364B),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        icon: const Icon(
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
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _counter(
                          decksQnt ?? '0',
                          'USER.DECKS',
                          Icons.style_outlined,
                          const Color(0xFFFFB800),
                        ),
                        Container(width: 1, height: 36, color: _border),
                        _counter(
                          '0',
                          'USER.CHAINS',
                          Icons.link,
                          DeckColors.textPrimary,
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          translate('USER.MY_DECKS'),
                          style: GoogleFonts.cinzel(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: DeckColors.textTitle,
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
          currentIndex: _SelectedTab.values.indexOf(_selectedTab),
          onTap: _onTapChange,
        ),
      ),
    );
  }
}

class _EmptyIllustration extends StatelessWidget {
  const _EmptyIllustration();

  Widget _card(Color color, double height, double angle) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        width: 62,
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: DeckColors.ink, width: 2),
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
            child: _card(const Color(0xFF39364B), 80, -10 * pi / 180),
          ),
          Positioned(
            right: 8,
            top: 8,
            child: _card(const Color(0xFF3E3358), 80, 10 * pi / 180),
          ),
          Container(
            width: 62,
            height: 84,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: DeckColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFB692F6), width: 2),
              boxShadow: const [
                BoxShadow(color: Color(0xFF15121C), offset: Offset(0, 5)),
              ],
            ),
            child: const Icon(
              Icons.sync_rounded,
              size: 30,
              color: Color(0xFFFFB800),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(18),
    );
    canvas.drawRRect(rrect, Paint()..color = const Color(0x8C2A2930));

    final paint =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFF4A4560);
    for (final metric in (Path()..addRRect(rrect)).computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 8), paint);
        distance += 14;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) => false;
}
