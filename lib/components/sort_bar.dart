import 'package:flutter/material.dart';
import 'package:forgebase/utils/deck_format.dart';
import 'package:forgebase/utils/translate.dart';

class SortBar extends StatelessWidget {
  static const _accent = Color(0xFFB692F6);
  static const _border = Color(0xFF3E3A4E);

  final String orderBy;
  final bool desc;
  final ValueChanged<String> onOrderChanged;
  final ValueChanged<bool> onDescChanged;

  const SortBar({
    super.key,
    required this.orderBy,
    required this.desc,
    required this.onOrderChanged,
    required this.onDescChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 8,
      children: [
        Flexible(
          child: Text(
            translate('HOME.SELECT_SORTING_METHOD'),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, color: DeckColors.textMuted),
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 160),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: DeckColors.surface,
              border: Border.all(color: _border),
              borderRadius: BorderRadius.circular(10),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: orderBy,
                isExpanded: true,
                items: [
                  const DropdownMenuItem(value: 'sas', child: Text('SAS')),
                  DropdownMenuItem(
                    value: 'name',
                    child: Text(
                      translate('DECK.NAME'),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const DropdownMenuItem(value: 'aerc', child: Text('AERC')),
                  DropdownMenuItem(
                    value: 'synergy',
                    child: Text(
                      translate('DECK.SYNERGY'),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                onChanged: (newOrder) {
                  if (newOrder != null) onOrderChanged(newOrder);
                },
              ),
            ),
          ),
        ),
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: DeckColors.surface,
            border: Border.all(color: _border),
            borderRadius: BorderRadius.circular(10),
          ),
          child: IconButton(
            onPressed: () => onDescChanged(!desc),
            icon: Icon(
              desc ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
              color: _accent,
            ),
          ),
        ),
      ],
    );
  }
}
