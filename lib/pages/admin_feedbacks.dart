import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:forgebase/components/background.dart';
import 'package:forgebase/utils/_firebase_collections.dart';
import 'package:forgebase/utils/feedback_category.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:google_fonts/google_fonts.dart';

class AdminFeedbacksPage extends StatefulWidget {
  const AdminFeedbacksPage({super.key});

  @override
  State<AdminFeedbacksPage> createState() => _AdminFeedbacksPageState();
}

class _AdminFeedbacksPageState extends State<AdminFeedbacksPage> {
  static const _pageSize = 20;

  final database = FirebaseColletion();
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> _docs = [];
  final Map<String?, int> _counts = {};
  String? _filter;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final email = FirebaseAuth.instance.currentUser?.email;
    bool admin = false;
    if (email != null) {
      try {
        admin = await database.isAdmin(email);
      } catch (_) {}
    }
    if (!mounted) return;
    if (!admin) {
      Navigator.pushReplacementNamed(context, '/settings');
      return;
    }
    await _reload();
  }

  Future<void> _loadCounts() async {
    try {
      final results = await Future.wait([
        database.countFeedbacks(),
        database.countFeedbacks(status: 'new'),
        database.countFeedbacks(status: 'read'),
      ]);
      if (!mounted) return;
      setState(() {
        _counts[null] = results[0];
        _counts['new'] = results[1];
        _counts['read'] = results[2];
      });
    } catch (_) {}
  }

  Future<void> _reload() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });
    _loadCounts();
    try {
      final snapshot = await database.getFeedbacks(status: _filter);
      if (!mounted) return;
      setState(() {
        _docs
          ..clear()
          ..addAll(snapshot.docs);
        _hasMore = snapshot.docs.length == _pageSize;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _hasError = true;
        _isLoading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || _docs.isEmpty) return;
    setState(() => _isLoadingMore = true);
    try {
      final snapshot = await database.getFeedbacks(
        status: _filter,
        startAfter: _docs.last,
      );
      if (!mounted) return;
      setState(() {
        _docs.addAll(snapshot.docs);
        _hasMore = snapshot.docs.length == _pageSize;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(translate('FEEDBACK.LOAD_ERROR'))));
    } finally {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  Future<void> _open(String id) async {
    await Navigator.pushNamed(
      context,
      '/admin/feedback',
      arguments: {'id': id},
    );
    if (mounted) _reload();
  }

  void _setFilter(String? filter) {
    if (_filter == filter) return;
    _filter = filter;
    _reload();
  }

  Widget _filterChip(String? value, String labelKey) {
    final selected = _filter == value;
    final count = _counts[value];
    return ChoiceChip(
      label: Text('${translate(labelKey)}${count == null ? '' : ' ($count)'}'),
      selected: selected,
      onSelected: (_) => _setFilter(value),
      showCheckmark: false,
      selectedColor: const Color(0xFFB692F6),
      backgroundColor: const Color(0xFF1C1B22).withValues(alpha: 0.4),
      side: BorderSide(
        color: selected ? const Color(0xFFB692F6) : const Color(0xFF6E6A80),
      ),
      labelStyle: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: selected ? const Color(0xFF1C1B22) : Colors.white,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
    );
  }

  Widget _item(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final category = FeedbackCategory.fromValue(data['category']?.toString());
    final created = data['created_at'];
    final isNew = data['status'] == 'new';
    final name = (data['user_name'] ?? '').toString();

    return Material(
      color: const Color(0xFF2A2930),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _open(doc.id),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Row(
                spacing: 8,
                children: [
                  CategoryBadge(category: category, small: true),
                  Expanded(
                    child: Text(
                      created is Timestamp
                          ? formatFeedbackDate(created.toDate())
                          : '',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFB7B2C6),
                      ),
                    ),
                  ),
                  if (isNew)
                    Row(
                      spacing: 5,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFB800),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        Text(
                          translate('FEEDBACK.STATUS_NEW'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFFFB800),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              Text(
                name.isEmpty ? (data['user_email'] ?? '').toString() : name,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                (data['message'] ?? '').toString(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: Color(0xFFD4CFE2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body() {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.only(top: 40),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_hasError) {
      return Padding(
        padding: const EdgeInsets.only(top: 40),
        child: Column(
          spacing: 12,
          children: [
            Text(
              translate('FEEDBACK.LOAD_ERROR'),
              style: const TextStyle(color: Color(0xFFB7B2C6)),
            ),
            OutlinedButton(
              onPressed: _reload,
              child: Text(translate('FEEDBACK.RETRY')),
            ),
          ],
        ),
      );
    }
    if (_docs.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 40),
        child: Text(
          translate('FEEDBACK.EMPTY'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 15, color: Color(0xFFB7B2C6)),
        ),
      );
    }
    return Column(
      spacing: 10,
      children: [
        for (final doc in _docs) _item(doc),
        if (_hasMore)
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton(
              onPressed: _isLoadingMore ? null : _loadMore,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFF6E6A80)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              child:
                  _isLoadingMore
                      ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                      : Text(translate('FEEDBACK.LOAD_MORE')),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          translate('FEEDBACK.ADMIN_TITLE'),
          style: GoogleFonts.cinzel(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF1C1B22).withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              spacing: 4,
              children: [
                const Icon(
                  Icons.shield_outlined,
                  size: 14,
                  color: Color(0xFFB692F6),
                ),
                Text(
                  translate('FEEDBACK.ADMIN_BADGE'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFFB692F6),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: CustomBackground()),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _filterChip(null, 'FEEDBACK.FILTER_ALL'),
                      _filterChip('new', 'FEEDBACK.FILTER_NEW'),
                      _filterChip('read', 'FEEDBACK.FILTER_READ'),
                    ],
                  ),
                  _body(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CategoryBadge extends StatelessWidget {
  final FeedbackCategory category;
  final bool small;

  const CategoryBadge({super.key, required this.category, this.small = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: small ? 10 : 12,
        vertical: small ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: category.color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Icon(
            category.icon,
            size: small ? 13 : 15,
            color: const Color(0xFF1C1B22),
          ),
          Text(
            translate(category.labelKey),
            style: TextStyle(
              fontSize: small ? 12 : 13,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1C1B22),
            ),
          ),
        ],
      ),
    );
  }
}
