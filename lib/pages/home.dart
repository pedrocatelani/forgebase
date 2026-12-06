import 'package:flutter/material.dart';
import 'package:forgebase/components/background.dart';
import 'package:forgebase/components/card.dart';
import 'package:forgebase/components/crystal_nav_bar.dart';
import 'package:forgebase/utils/translate.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:forgebase/components/search_dialog.dart';
import 'package:forgebase/components/sort_bar.dart';
import 'package:forgebase/utils/deck_format.dart';
import 'package:google_fonts/google_fonts.dart';

enum _SelectedTab { home, user, settings }

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const int _pageSize = 20;
  static const int _maxWindow = _pageSize * 3;
  static const double _loadThreshold = 600;

  String orderBy = 'sas';
  String searchTerm = '';
  bool desc = true;
  final ScrollController _scrollController = ScrollController();
  bool isLoading = false;
  bool loadingAbove = false;
  bool hasMoreAbove = false;
  bool hasMoreBelow = true;
  bool reloadAfterCurrentLoad = false;
  int queryVersion = 0;
  List<QueryDocumentSnapshot> documents = [];
  DocumentSnapshot? firstDoc;
  DocumentSnapshot? lastDoc;
  late final SearchHelper searchHelper;
  _SelectedTab _selectedTab = _SelectedTab.home;

  void _onTapChange(int index) {
    setState(() {
      _selectedTab = _SelectedTab.values[index];
    });

    Navigator.pushNamed(context, '/${_SelectedTab.values[index].name}');
  }

  @override
  void initState() {
    super.initState();
    searchHelper = SearchHelper(
      onSearchChanged: () {
        setState(() {});
        _resetAndLoad();
      },
    );
    _scrollController.addListener(_scrollListener);
    loadBelow();
  }

  @override
  void dispose() {
    searchHelper.dispose();
    _scrollController.removeListener(_scrollListener);
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollListener() {
    if (isLoading || !_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (hasMoreBelow &&
        position.maxScrollExtent - position.pixels <= _loadThreshold) {
      loadBelow();
    } else if (hasMoreAbove && position.pixels <= _loadThreshold) {
      loadAbove();
    }
  }

  void _resetAndLoad() {
    setState(() {
      queryVersion++;
      documents = [];
      firstDoc = null;
      lastDoc = null;
      hasMoreAbove = false;
      hasMoreBelow = true;
      loadingAbove = false;
    });

    if (isLoading) {
      reloadAfterCurrentLoad = true;
      return;
    }

    loadBelow();
  }

  Future<void> loadBelow() async {
    if (isLoading || !hasMoreBelow) return;

    setState(() {
      isLoading = true;
      loadingAbove = false;
    });

    final int currentQueryVersion = queryVersion;

    try {
      final String querySearchTerm =
          searchHelper.searchTerm.trim().toLowerCase();
      final bool isSearching = querySearchTerm.isNotEmpty;
      Query query = FirebaseFirestore.instance.collection('decks');

      query = query.orderBy(orderBy, descending: desc);

      if (!isSearching) {
        if (lastDoc != null) query = query.startAfterDocument(lastDoc!);
        query = query.limit(_pageSize);
      }

      QuerySnapshot snapshot = await query.get();
      if (!mounted || currentQueryVersion != queryVersion) return;

      if (isSearching) {
        final filteredDocs =
            snapshot.docs.where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              final name = (data['name'] ?? '').toString().toLowerCase();
              return name.contains(querySearchTerm);
            }).toList();

        setState(() {
          documents.addAll(filteredDocs);
          hasMoreBelow = false;
        });
        return;
      }

      final hadDocs = documents.isNotEmpty;
      var dropped = 0;
      setState(() {
        if (snapshot.docs.isNotEmpty) {
          documents.addAll(snapshot.docs);
          lastDoc = snapshot.docs.last;
        }
        hasMoreBelow = snapshot.docs.length == _pageSize;
        if (documents.length > _maxWindow) {
          documents.removeRange(0, _pageSize);
          dropped = _pageSize;
          hasMoreAbove = true;
        }
        firstDoc = documents.isEmpty ? null : documents.first;
      });

      if (dropped > 0 && _scrollController.hasClients) {
        _scrollController.jumpTo(
          (_scrollController.offset - dropped * CardWidget.extent).clamp(
            0.0,
            double.infinity,
          ),
        );
      }

      if (!hasMoreBelow && hadDocs && mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(translate('HOME.END_OF_LIST'))));
      }
    } catch (e) {
      debugPrint('error loading data: $e');
      if (!mounted || currentQueryVersion != queryVersion) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(translate('HOME.LOAD_ERROR'))));
    } finally {
      _finishLoad();
    }
  }

  Future<void> loadAbove() async {
    if (isLoading || !hasMoreAbove || firstDoc == null) return;

    setState(() {
      isLoading = true;
      loadingAbove = true;
    });

    final int currentQueryVersion = queryVersion;

    try {
      final snapshot =
          await FirebaseFirestore.instance
              .collection('decks')
              .orderBy(orderBy, descending: desc)
              .endBeforeDocument(firstDoc!)
              .limitToLast(_pageSize)
              .get();
      if (!mounted || currentQueryVersion != queryVersion) return;

      final added = snapshot.docs.length;
      setState(() {
        if (added > 0) documents.insertAll(0, snapshot.docs);
        hasMoreAbove = added == _pageSize;
        if (documents.length > _maxWindow) {
          documents.removeRange(documents.length - _pageSize, documents.length);
          hasMoreBelow = true;
        }
        firstDoc = documents.isEmpty ? null : documents.first;
        lastDoc = documents.isEmpty ? null : documents.last;
      });

      if (added > 0 && _scrollController.hasClients) {
        _scrollController.jumpTo(
          _scrollController.offset + added * CardWidget.extent,
        );
      }
    } catch (e) {
      debugPrint('error loading data: $e');
      if (!mounted || currentQueryVersion != queryVersion) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(translate('HOME.LOAD_ERROR'))));
    } finally {
      _finishLoad();
    }
  }

  void _finishLoad() {
    if (!mounted) return;
    setState(() {
      isLoading = false;
      loadingAbove = false;
    });

    if (reloadAfterCurrentLoad) {
      reloadAfterCurrentLoad = false;
      loadBelow();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const CustomBackground(),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              translate('HOME.GLOBAL_DECKS'),
                              style: GoogleFonts.cinzel(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: DeckColors.textTitle,
                              ),
                            ),
                            Text(
                              translate('HOME.GLOBAL_DECKS_SUBTITLE'),
                              style: const TextStyle(
                                fontSize: 13,
                                color: DeckColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          color: Color(0xFF39364B),
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          tooltip: translate('HOME.SEARCH_DECKS'),
                          icon: const Icon(Icons.search),
                          onPressed: () => searchHelper.openSearch(context),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SortBar(
                    orderBy: orderBy,
                    desc: desc,
                    onOrderChanged: (v) {
                      setState(() => orderBy = v);
                      _resetAndLoad();
                    },
                    onDescChanged: (v) {
                      setState(() => desc = v);
                      _resetAndLoad();
                    },
                  ),
                ),
                if (searchHelper.searchTerm.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(12, 0, 4, 0),
                        decoration: BoxDecoration(
                          color: const Color(0xFF39364B),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.search,
                              size: 14,
                              color: Color(0xFFB692F6),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                searchHelper.searchTerm,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            IconButton(
                              tooltip: translate('HOME.CLEAR_SEARCH'),
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.close, size: 16),
                              onPressed: searchHelper.clearSearch,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                SizedBox(
                  height: 3,
                  child: loadingAbove ? const LinearProgressIndicator() : null,
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child:
                        documents.isEmpty && isLoading
                            ? Center(child: CircularProgressIndicator())
                            : documents.isEmpty && !isLoading && !hasMoreBelow
                            ? Center(
                              child: Text(translate('HOME.NO_DECKS_FOUND')),
                            )
                            : CustomScrollView(
                              controller: _scrollController,
                              slivers: [
                                SliverFixedExtentList(
                                  itemExtent: CardWidget.extent,
                                  delegate: SliverChildBuilderDelegate(
                                    (context, index) => CardWidget(
                                      data: documents[index].data() as Map,
                                    ),
                                    childCount: documents.length,
                                  ),
                                ),
                                SliverToBoxAdapter(
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                      top: 8,
                                      bottom:
                                          MediaQuery.of(
                                            context,
                                          ).padding.bottom +
                                          8,
                                    ),
                                    child:
                                        !hasMoreBelow && !isLoading
                                            ? Center(
                                              child: Text(
                                                translate('HOME.NO_MORE_DECKS'),
                                                style: TextStyle(
                                                  color: const Color.fromARGB(
                                                    255,
                                                    160,
                                                    118,
                                                    233,
                                                  ),
                                                  fontSize: 16,
                                                ),
                                              ),
                                            )
                                            : null,
                                  ),
                                ),
                              ],
                            ),
                  ),
                ),
                SizedBox(
                  height: 3,
                  child:
                      isLoading && !loadingAbove && documents.isNotEmpty
                          ? const LinearProgressIndicator()
                          : null,
                ),
              ],
            ),
          ),
        ],
      ),
      extendBody: true,
      bottomNavigationBar: ForgebaseCrystalNavigationBar(
        currentIndex: _SelectedTab.values.indexOf(_selectedTab),
        onTap: _onTapChange,
      ),
    );
  }
}
