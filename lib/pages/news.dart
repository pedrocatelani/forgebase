import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:forgebase/components/forge_card.dart';
import 'package:forgebase/components/sub_page.dart';
import 'package:forgebase/theme/forge_theme.dart';
import 'package:forgebase/utils/changelog.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:google_fonts/google_fonts.dart';

class NewsPage extends StatefulWidget {
  const NewsPage({super.key});

  @override
  State<NewsPage> createState() => _NewsPageState();
}

class _NewsPageState extends State<NewsPage> {
  @override
  void initState() {
    super.initState();
    markNewsSeen();
  }

  @override
  Widget build(BuildContext context) {
    final fb = context.fb;
    final format = DateFormat.yMMMd(context.locale.toLanguageTag());
    return SubPage(
      title: translate('NEWS.TITLE'),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 56, 16, 32),
        itemCount: changelog.length,
        itemBuilder: (context, index) {
          final entry = changelog[index];
          final first = index == 0;
          final last = index == changelog.length - 1;
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                SizedBox(
                  width: 16,
                  child: Column(
                    children: [
                      Container(
                        width: 2,
                        height: 22,
                        color: first ? Colors.transparent : fb.divider,
                      ),
                      Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: first ? fb.secondary : fb.primary,
                          border: Border.all(color: fb.ink, width: 2),
                        ),
                      ),
                      Expanded(
                        child: Container(
                          width: 2,
                          color: last ? Colors.transparent : fb.divider,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: ForgeCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 6,
                        children: [
                          Text(
                            translate(entry.titleKey),
                            style: GoogleFonts.cinzel(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: fb.title,
                            ),
                          ),
                          Text(
                            format.format(entry.date),
                            style: TextStyle(fontSize: 12, color: fb.primary),
                          ),
                          Text(
                            translate(entry.textKey),
                            style: TextStyle(
                              fontSize: 14,
                              color: fb.muted,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
