import 'package:flutter/material.dart';
import 'package:forgebase/components/background.dart';
import 'package:forgebase/components/house_avatar.dart';
import 'package:forgebase/utils/deck_format.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:google_fonts/google_fonts.dart';

class SyncSelectPage extends StatefulWidget {
  const SyncSelectPage({super.key});

  @override
  State<SyncSelectPage> createState() => _SyncSelectPageState();
}

class _SyncSelectPageState extends State<SyncSelectPage> {
  static const _accent = Color(0xFFB692F6);
  static const _shadow = Color(0xFF15121C);

  List<Map> _decks = [];
  final Set<String> _selected = {};
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final args = ModalRoute.of(context)?.settings.arguments;
    _decks = args is List ? args.whereType<Map>().toList() : [];
    _selected.addAll(_decks.map((d) => '${d['vaulId']}'));
  }

  bool get _allSelected => _selected.length == _decks.length;

  void _toggleAll() {
    setState(() {
      if (_allSelected) {
        _selected.clear();
      } else {
        _selected.addAll(_decks.map((d) => '${d['vaulId']}'));
      }
    });
  }

  void _toggle(String id) {
    setState(() {
      if (!_selected.remove(id)) _selected.add(id);
    });
  }

  void _confirm() {
    if (_selected.isEmpty) return;
    Navigator.pop(
      context,
      _decks.where((d) => _selected.contains('${d['vaulId']}')).toList(),
    );
  }

  Widget _tile(Map deck) {
    final id = '${deck['vaulId']}';
    final selected = _selected.contains(id);
    final houses = List<dynamic>.from(deck['housesNames'] ?? const []);
    final sas = numField(deck, 'sas');
    final tier = sasTier(sas);
    final abandoned = deck['abandoned'] == true;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _toggle(id),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: DeckColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? _accent : DeckColors.ink,
                width: 2,
              ),
              boxShadow: const [
                BoxShadow(color: _shadow, offset: Offset(0, 4)),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: selected ? _accent : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: selected ? _accent : DeckColors.textMuted,
                      width: 2,
                    ),
                  ),
                  child:
                      selected
                          ? const Icon(
                            Icons.check,
                            size: 16,
                            color: Color(0xFF1C1B22),
                          )
                          : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          for (var i = 0; i < houses.length; i++)
                            Align(
                              widthFactor: i == 0 ? 1 : 0.7,
                              child: HouseAvatar(
                                name: '${houses[i]}',
                                size: 26,
                                borderColor: DeckColors.surface,
                              ),
                            ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              formatExpansion('${deck['expansion'] ?? ''}'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10,
                                color: DeckColors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${deck['name'] ?? ''}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cinzel(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: DeckColors.textTitle,
                        ),
                      ),
                      if (abandoned) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF3E3358),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            translate('EDIT_USER.SYNC_ABANDONED_TAG'),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFFFB800),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: tier.color,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    formatStat(context, sas),
                    style: GoogleFonts.cinzel(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: DeckColors.ink,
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

  @override
  Widget build(BuildContext context) {
    final count = _selected.length;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(translate('EDIT_USER.SYNC_SELECT_TITLE')),
        actions: [
          TextButton(
            onPressed: _decks.isEmpty ? null : _toggleAll,
            child: Text(
              translate(
                _allSelected
                    ? 'EDIT_USER.SYNC_SELECT_NONE'
                    : 'EDIT_USER.SYNC_SELECT_ALL',
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          const CustomBackground(),
          Positioned.fill(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      translate('EDIT_USER.SYNC_SELECT_HINT'),
                      style: const TextStyle(
                        fontSize: 13,
                        color: DeckColors.textMuted,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: [for (final deck in _decks) _tile(deck)],
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    decoration: const BoxDecoration(
                      color: DeckColors.surfaceSunken,
                      border: Border(top: BorderSide(color: DeckColors.ink)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          translate(
                            'EDIT_USER.SYNC_SELECTED_COUNT',
                            namedArgs: {
                              'count': count.toString(),
                              'total': _decks.length.toString(),
                            },
                          ),
                          style: const TextStyle(
                            fontSize: 13,
                            color: DeckColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ElevatedButton(
                          onPressed: count == 0 ? null : _confirm,
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 52),
                            backgroundColor: _accent,
                            foregroundColor: const Color(0xFF1C1B22),
                            disabledBackgroundColor: const Color(0xFF39364B),
                          ),
                          child: Text(
                            translate(
                              'EDIT_USER.SYNC_BRING_SELECTED',
                              namedArgs: {'count': count.toString()},
                            ),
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}
