import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:forgebase/utils/_firebase_collections.dart';
import 'package:forgebase/utils/deck_format.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:google_fonts/google_fonts.dart';

enum _PendingChoice { all, select }

String _errorMessage(int status) {
  switch (status) {
    case 401:
      return translate('EDIT_USER.SYNC_ERROR_API_KEY');
    case 429:
      return translate('EDIT_USER.SYNC_ERROR_RATE_LIMIT');
    case 0:
      return translate('EDIT_USER.SYNC_ERROR_NETWORK');
    default:
      return translate(
        'EDIT_USER.SYNC_ERROR_STATUS',
        namedArgs: {'status': status.toString()},
      );
  }
}

void _showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<void> runDoKSync(
  BuildContext context, {
  required ValueChanged<String?> onProgress,
}) async {
  final email = FirebaseAuth.instance.currentUser?.email;
  if (email == null) return;
  final database = FirebaseColletion();

  try {
    onProgress(translate('EDIT_USER.SYNC_FETCHING', namedArgs: {'count': '0'}));

    DeckSyncResult result;
    try {
      result = await database.syncDoK(
        email,
        onFetch:
            (count) => onProgress(
              translate(
                'EDIT_USER.SYNC_FETCHING',
                namedArgs: {'count': count.toString()},
              ),
            ),
        onProgress:
            (done, total) => onProgress(
              translate(
                'EDIT_USER.SYNC_PROGRESS',
                namedArgs: {'done': done.toString(), 'total': total.toString()},
              ),
            ),
      );
    } catch (_) {
      result = DeckSyncResult()..status = 0;
    }

    if (!context.mounted) return;

    if (result.status != 200) {
      _showSnack(context, _errorMessage(result.status));
      return;
    }

    onProgress(null);
    final choice = await showDialog<_PendingChoice>(
      context: context,
      builder: (_) => _SyncSummaryDialog(result: result),
    );
    if (!context.mounted || choice == null) return;

    List<Map>? selected = result.pending;
    if (choice == _PendingChoice.select) {
      final picked = await Navigator.pushNamed(
        context,
        '/sync-select',
        arguments: result.pending,
      );
      selected = picked is List ? picked.whereType<Map>().toList() : null;
      if (!context.mounted || selected == null || selected.isEmpty) return;
    }

    onProgress(
      translate(
        'EDIT_USER.SYNC_IMPORTING',
        namedArgs: {'done': '0', 'total': selected.length.toString()},
      ),
    );
    final imported = await database.importSelectedDecks(
      email,
      selected,
      onProgress:
          (done, total) => onProgress(
            translate(
              'EDIT_USER.SYNC_IMPORTING',
              namedArgs: {'done': done.toString(), 'total': total.toString()},
            ),
          ),
    );
    if (!context.mounted) return;

    final parts = <String>[
      translate(
        'EDIT_USER.SYNC_IMPORTED',
        namedArgs: {'count': imported.imported.toString()},
      ),
      if (imported.ownedByOthers > 0)
        translate(
          'EDIT_USER.SYNC_OWNED_BY_OTHERS',
          namedArgs: {'count': imported.ownedByOthers.toString()},
        ),
      if (imported.failed > 0)
        translate(
          'EDIT_USER.SYNC_FAILED',
          namedArgs: {'count': imported.failed.toString()},
        ),
    ];
    _showSnack(context, parts.join(' · '));
  } finally {
    onProgress(null);
  }
}

class _SyncSummaryDialog extends StatelessWidget {
  const _SyncSummaryDialog({required this.result});

  final DeckSyncResult result;

  static const _accent = Color(0xFFB692F6);
  static const _amber = Color(0xFFFFB800);
  static const _button = Color(0xFF39364B);

  Widget _line(IconData icon, String key, int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(translate(key, namedArgs: {'count': count.toString()})),
          ),
        ],
      ),
    );
  }

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _button,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12),
      ),
    );
  }

  Widget _pendingBlock() {
    final pending = result.pending;
    final names = pending.take(3).map((d) => '${d['name']}').toList();
    final extra = pending.length - names.length;
    final abandoned = pending.where((d) => d['abandoned'] == true).length;

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: DeckColors.surfaceSunken,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _amber),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: _amber,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${pending.length}',
                  style: GoogleFonts.cinzel(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF1C1B22),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  translate(
                    'EDIT_USER.SYNC_PENDING_QUESTION',
                    namedArgs: {'count': pending.length.toString()},
                  ),
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final name in names) _chip(name),
              if (extra > 0) _chip('+$extra'),
            ],
          ),
          if (abandoned > 0) ...[
            const SizedBox(height: 10),
            Text(
              translate(
                'EDIT_USER.SYNC_PENDING_ABANDONED',
                namedArgs: {'count': abandoned.toString()},
              ),
              style: const TextStyle(fontSize: 12, color: DeckColors.textMuted),
            ),
          ],
        ],
      ),
    );
  }

  Widget _filled(
    BuildContext context,
    String label,
    Color background,
    Color foreground,
    _PendingChoice choice,
  ) {
    return ElevatedButton(
      onPressed: () => Navigator.pop(context, choice),
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(double.infinity, 48),
        backgroundColor: background,
        foregroundColor: foreground,
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasPending = result.pending.isNotEmpty;

    return AlertDialog(
      title: Text(translate('EDIT_USER.SYNC_DONE_TITLE')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (result.total == 0)
              Text(translate('EDIT_USER.SYNC_NO_DECKS'))
            else ...[
              if (result.updated > 0)
                _line(Icons.sync, 'EDIT_USER.SYNC_UPDATED', result.updated),
              if (result.unchanged > 0)
                _line(
                  Icons.check_circle_outline,
                  'EDIT_USER.SYNC_UNCHANGED',
                  result.unchanged,
                ),
              if (result.ownedByOthers.isNotEmpty) ...[
                _line(
                  Icons.block,
                  'EDIT_USER.SYNC_OWNED_BY_OTHERS',
                  result.ownedByOthers.length,
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 28),
                  child: Text(result.ownedByOthers.join('\n')),
                ),
              ],
              if (result.failed > 0)
                _line(
                  Icons.error_outline,
                  'EDIT_USER.SYNC_FAILED',
                  result.failed,
                ),
              if (hasPending) _pendingBlock(),
            ],
            if (hasPending) ...[
              const SizedBox(height: 16),
              _filled(
                context,
                translate(
                  'EDIT_USER.SYNC_BRING_ALL',
                  namedArgs: {'count': result.pending.length.toString()},
                ),
                _accent,
                const Color(0xFF1C1B22),
                _PendingChoice.all,
              ),
              const SizedBox(height: 8),
              _filled(
                context,
                translate('EDIT_USER.SYNC_SELECT'),
                _button,
                DeckColors.textPrimary,
                _PendingChoice.select,
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            translate(hasPending ? 'EDIT_USER.SYNC_NOT_NOW' : 'COMMON.CLOSE'),
          ),
        ),
      ],
    );
  }
}
