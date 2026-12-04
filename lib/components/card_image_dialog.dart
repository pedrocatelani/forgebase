import 'package:flutter/material.dart';
import 'package:forgebase/utils/deck_format.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:google_fonts/google_fonts.dart';

Future<void> showCardImage(BuildContext context, String title, String url) {
  return showDialog<void>(
    context: context,
    builder: (context) => _CardImageDialog(title: title, url: url),
  );
}

class _CardImageDialog extends StatelessWidget {
  const _CardImageDialog({required this.title, required this.url});
  final String title;
  final String url;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(16),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 48),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: InteractiveViewer(
                    minScale: 1,
                    maxScale: 4,
                    child: Image.network(
                      url,
                      fit: BoxFit.contain,
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return const AspectRatio(
                          aspectRatio: 63 / 88,
                          child: Center(child: CircularProgressIndicator()),
                        );
                      },
                      errorBuilder:
                          (context, error, stack) => Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: DeckColors.surface,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              translate('DECK.CARD_IMAGE_ERROR'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: DeckColors.textPrimary,
                              ),
                            ),
                          ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.cinzel(
                    fontSize: 16,
                    color: DeckColors.textTitle,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: Semantics(
              button: true,
              label: translate('DECK.CLOSE'),
              child: SizedBox(
                width: 44,
                height: 44,
                child: IconButton(
                  tooltip: translate('DECK.CLOSE'),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
