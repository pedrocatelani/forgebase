import 'package:flutter/material.dart';
import 'package:forgebase/components/tournament_widgets.dart';
import 'package:forgebase/utils/deck_format.dart';
import 'package:forgebase/utils/swiss.dart';
import 'package:forgebase/utils/translate.dart';

class ReportResult {
  const ReportResult(this.winner, this.keysA, this.keysB);

  final String winner;
  final int keysA;
  final int keysB;
}

Future<ReportResult?> showReportSheet(
  BuildContext context, {
  required String nameA,
  required String nameB,
  ReportResult? initial,
}) {
  return showModalBottomSheet<ReportResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: DeckColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder:
        (_) => SafeArea(
          top: false,
          child: ReportSheet(nameA: nameA, nameB: nameB, initial: initial),
        ),
  );
}

class ReportSheet extends StatefulWidget {
  const ReportSheet({
    super.key,
    required this.nameA,
    required this.nameB,
    this.initial,
  });

  final String nameA;
  final String nameB;
  final ReportResult? initial;

  @override
  State<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<ReportSheet> {
  String _winner = '';
  int _keysA = 0;
  int _keysB = 0;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) {
      _winner = initial.winner;
      _keysA = initial.keysA;
      _keysB = initial.keysB;
    }
  }

  bool get _valid {
    if (_winner.isEmpty) return false;
    final winnerKeys = _winner == 'a' ? _keysA : _keysB;
    final loserKeys = _winner == 'a' ? _keysB : _keysA;
    return validResult(_winner, winnerKeys, loserKeys);
  }

  bool get _invalidKeys =>
      _winner.isNotEmpty &&
      (_winner == 'a' ? _keysA < _keysB : _keysB < _keysA);

  bool get _tie => _winner.isNotEmpty && _keysA == _keysB;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    translate('TOURNAMENT.REPORT_TITLE'),
                    style: titleStyle(20),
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
            Text(
              translate('TOURNAMENT.REPORT_WINNER'),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: TColors.muted,
              ),
            ),
            Row(
              spacing: 10,
              children: [
                Expanded(child: _winnerOption('a', widget.nameA)),
                Expanded(child: _winnerOption('b', widget.nameB)),
              ],
            ),
            Text(
              translate('TOURNAMENT.REPORT_KEYS'),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: TColors.muted,
              ),
            ),
            _keysRow(widget.nameA, _keysA, (v) => setState(() => _keysA = v)),
            _keysRow(widget.nameB, _keysB, (v) => setState(() => _keysB = v)),
            if (_invalidKeys)
              _note(translate('TOURNAMENT.REPORT_INVALID'), TColors.red)
            else if (_tie)
              _note(translate('TOURNAMENT.REPORT_TIME'), TColors.gold),
            TButton(
              label: translate('TOURNAMENT.REPORT_SEND'),
              onPressed:
                  _valid
                      ? () => Navigator.pop(
                        context,
                        ReportResult(_winner, _keysA, _keysB),
                      )
                      : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _note(String text, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Icon(Icons.info_outline, size: 18, color: color),
        Expanded(
          child: Text(text, style: TextStyle(fontSize: 13, color: color)),
        ),
      ],
    );
  }

  Widget _winnerOption(String side, String name) {
    final selected = _winner == side;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() => _winner = side),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF3E3358) : TColors.field,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? TColors.primary : const Color(0xFF4A4660),
              width: selected ? 2 : 1,
            ),
          ),
          child: Text(
            name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }

  Widget _keysRow(String name, int value, ValueChanged<int> onChanged) {
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        for (var i = 0; i <= 3; i++)
          Semantics(
            button: true,
            selected: value == i,
            label: '$name: $i',
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onChanged(i),
              child: Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: value == i ? TColors.primary : TColors.field,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF4A4660)),
                ),
                child: Text(
                  '$i',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: value == i ? TColors.bg : DeckColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
