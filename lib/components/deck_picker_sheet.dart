import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:forgebase/theme/forge_theme.dart';
import 'package:forgebase/components/tournament_widgets.dart';
import 'package:forgebase/utils/deck_format.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:forgebase/utils/search_text.dart';

class DeckPick {
  const DeckPick(this.deck);

  final Map<String, dynamic>? deck;
}

Future<DeckPick?> showDeckPicker(
  BuildContext context, {
  String selectedId = '',
}) {
  return showModalBottomSheet<DeckPick>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.fb.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder:
        (_) => SafeArea(
          top: false,
          child: DeckPickerSheet(selectedId: selectedId),
        ),
  );
}

class DeckPickerSheet extends StatefulWidget {
  const DeckPickerSheet({super.key, this.selectedId = ''});

  final String selectedId;

  @override
  State<DeckPickerSheet> createState() => _DeckPickerSheetState();
}

class _DeckPickerSheetState extends State<DeckPickerSheet> {
  final TextEditingController _search = TextEditingController();
  late final Future<QuerySnapshot<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future =
        FirebaseFirestore.instance
            .collection('decks')
            .where(
              'user_email',
              isEqualTo: FirebaseAuth.instance.currentUser?.email,
            )
            .get();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  num _sas(Map<String, dynamic> deck) {
    final sas = deck['sas'];
    return sas is num ? sas : 0;
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height * 0.85;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      translate('TOURNAMENT.PICK_DECK'),
                      style: titleStyle(20, context.fb.title),
                    ),
                  ),
                  IconButton(
                    tooltip: translate('COMMON.CLOSE'),
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: translate('TOURNAMENT.SEARCH_DECK'),
                  prefixIcon: Icon(Icons.search, color: context.fb.primary),
                  suffixIcon:
                      _search.text.isEmpty
                          ? null
                          : IconButton(
                            tooltip: translate('TOURNAMENT.CLEAR'),
                            icon: const Icon(Icons.close),
                            onPressed: () => setState(_search.clear),
                          ),
                  filled: true,
                  fillColor: context.fb.sunken,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide(color: context.fb.primary),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide(color: context.fb.primary, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  future: _future,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Text(translate('TOURNAMENT.ERROR_GENERIC')),
                      );
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final all = [
                      for (final doc in snapshot.data!.docs) doc.data(),
                    ]..sort((a, b) => _sas(b).compareTo(_sas(a)));
                    final term = normalizeSearch(_search.text);
                    final decks = [
                      for (final deck in all)
                        if (term.isEmpty ||
                            normalizeSearch(
                              '${deck['name'] ?? ''}',
                            ).contains(term))
                          deck,
                    ];
                    return _list(all.length, decks);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _list(int total, List<Map<String, dynamic>> decks) {
    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            _search.text.trim().isEmpty
                ? translate(
                  'TOURNAMENT.DECKS_SORTED',
                  namedArgs: {'count': '$total'},
                )
                : translate(
                  'TOURNAMENT.DECKS_FOUND',
                  namedArgs: {'count': '${decks.length}', 'total': '$total'},
                ),
            style: TextStyle(fontSize: 13, color: context.fb.muted),
          ),
        ),
        for (final deck in decks)
          _DeckTile(
            deck: deck,
            selected: '${deck['vaulId']}' == widget.selectedId,
            onTap: () => Navigator.pop(context, DeckPick(deck)),
          ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => Navigator.pop(context, const DeckPick(null)),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 52),
            foregroundColor: context.fb.text,
            side: BorderSide(color: context.fb.divider),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Text(
            translate('TOURNAMENT.NO_DECK_ACTION'),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}

class _DeckTile extends StatelessWidget {
  const _DeckTile({
    required this.deck,
    required this.selected,
    required this.onTap,
  });

  final Map<String, dynamic> deck;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sas = deck['sas'];
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: context.fb.divider)),
          ),
          child: Row(
            spacing: 12,
            children: [
              SasMedallion(sas: sas is num ? sas : 0, size: 44),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${deck['name'] ?? ''}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      formatExpansion('${deck['expansion'] ?? ''}'),
                      style: TextStyle(
                        fontSize: 12,
                        color: context.fb.subtle,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected) Icon(Icons.check, color: context.fb.primary),
            ],
          ),
        ),
      ),
    );
  }
}
