import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:forgebase/components/tournament_widgets.dart';
import 'package:forgebase/utils/deck_format.dart';
import 'package:forgebase/utils/translate.dart';

class FeeCard extends StatelessWidget {
  const FeeCard({super.key, required this.fee, required this.pixKey});

  final num fee;
  final String pixKey;

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: pixKey));
    if (context.mounted) {
      showTournamentSnack(context, translate('TOURNAMENT.PIX_COPIED'));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2518),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF5C4A1E)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Row(
            spacing: 8,
            children: [
              const Icon(Icons.paid_outlined, color: TColors.gold, size: 20),
              Expanded(
                child: Text(
                  translate(
                    'TOURNAMENT.FEE_TITLE',
                    namedArgs: {'value': formatMoney(fee)},
                  ),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
              Text(
                translate('TOURNAMENT.FEE_PAID_TO_ORGANIZER'),
                style: const TextStyle(fontSize: 12, color: TColors.muted),
              ),
            ],
          ),
          if (pixKey.isNotEmpty)
            Container(
              padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
              decoration: BoxDecoration(
                color: const Color(0xFF1F1D17),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          translate('TOURNAMENT.PIX_KEY'),
                          style: const TextStyle(
                            fontSize: 12,
                            color: TColors.muted,
                          ),
                        ),
                        Text(
                          pixKey,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _copy(context),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(44, 44),
                      backgroundColor: TColors.chip,
                      foregroundColor: DeckColors.textPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.copy, size: 16),
                    label: Text(translate('TOURNAMENT.COPY')),
                  ),
                ],
              ),
            ),
          Text(
            translate('TOURNAMENT.FEE_DISCLAIMER'),
            style: const TextStyle(fontSize: 12, color: Color(0xFFE9D9A6)),
          ),
        ],
      ),
    );
  }
}
