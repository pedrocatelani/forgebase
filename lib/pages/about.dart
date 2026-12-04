import 'package:flutter/material.dart';
import 'package:forgebase/utils/deck_format.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

const _gold = Color(0xFFC9A24A);
const _goldLine = Color(0xFF5E4718);
const _divider = Color(0xFF2E2C37);
const _muted = Color(0xFF8F8AA3);

const _team = [
  'Pedro Catelani',
  'Tales Brandt',
  'Gustavo Souza',
  'Gustavo Minghetti',
];

const _links = [
  ('ABOUT.LINK_FORGEBASE', 'https://github.com/pedrocatelani/forgebase'),
  ('ABOUT.LINK_GAS', 'https://github.com/pedrocatelani/aerc-sas-kf'),
  ('ABOUT.LINK_DOK', 'https://decksofkeyforge.com/about'),
  ('ABOUT.LINK_CHALLONGE', 'https://challonge.com/pt_BR/connect.html'),
];

Future<void> _launchUrl(String urlString) async {
  final Uri url = Uri.parse(urlString);

  if (!await launchUrl(url)) {
    throw Exception('Não foi possível lançar $urlString');
  }
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF17161C),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 48),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _backButton(context),
              const SizedBox(height: 24),
              _intro(),
              for (var i = 1; i <= 3; i++) _chapter(i),
              _quote(),
              const SizedBox(height: 28),
              _sectionLabel('ABOUT.TEAM'),
              for (final name in _team) _teamRow(name),
              const SizedBox(height: 28),
              _sectionLabel('ABOUT.LINKS'),
              for (final link in _links) _linkRow(link.$1, link.$2),
              const SizedBox(height: 32),
              const Center(
                child: Text(
                  'Fatec São José do Rio Preto',
                  style: TextStyle(fontSize: 12, color: Color(0xFF6F6A82)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _backButton(BuildContext context) {
    return Semantics(
      button: true,
      label: translate('ABOUT.BACK'),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.pushReplacementNamed(context, '/settings'),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF3A3746)),
          ),
          child: const Icon(Icons.chevron_left, color: DeckColors.textPrimary),
        ),
      ),
    );
  }

  Widget _intro() {
    return Container(
      padding: const EdgeInsets.only(bottom: 24),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _goldLine)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'FORGEBASE',
            style: GoogleFonts.cinzel(
              fontSize: 13,
              letterSpacing: 4,
              color: _gold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            translate('ABOUT.TITLE'),
            style: GoogleFonts.cinzel(
              fontSize: 34,
              color: DeckColors.textTitle,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            translate('ABOUT.SUBTITLE'),
            style: const TextStyle(fontSize: 16, color: Color(0xFFC9C2DE)),
          ),
        ],
      ),
    );
  }

  Widget _chapter(int n) {
    const numerals = ['I', 'II', 'III'];
    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 34,
            child: Text(
              numerals[n - 1],
              style: GoogleFonts.cinzel(fontSize: 28, color: _gold),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  translate('ABOUT.CH${n}_TITLE'),
                  style: GoogleFonts.cinzel(
                    fontSize: 18,
                    color: DeckColors.textTitle,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  translate('ABOUT.CH${n}_META'),
                  style: const TextStyle(fontSize: 12, color: _muted),
                ),
                const SizedBox(height: 8),
                Text(
                  translate('ABOUT.CH${n}_TEXT'),
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.65,
                    color: Color(0xFFB9B5C8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _quote() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 32),
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: const BoxDecoration(
        border: Border.symmetric(horizontal: BorderSide(color: _goldLine)),
      ),
      child: Text(
        translate('ABOUT.QUOTE'),
        textAlign: TextAlign.center,
        style: GoogleFonts.cinzel(
          fontSize: 20,
          color: const Color(0xFFFFD467),
          height: 1.4,
        ),
      ),
    );
  }

  Widget _sectionLabel(String key) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        translate(key),
        style: GoogleFonts.cinzel(fontSize: 13, letterSpacing: 3, color: _gold),
      ),
    );
  }

  Widget _teamRow(String name) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _divider)),
      ),
      child: Text(
        name,
        style: const TextStyle(fontSize: 17, color: DeckColors.textPrimary),
      ),
    );
  }

  Widget _linkRow(String labelKey, String url) {
    return InkWell(
      onTap: () => _launchUrl(url),
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: _divider)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                translate(labelKey),
                style: const TextStyle(
                  fontSize: 16,
                  color: DeckColors.textPrimary,
                ),
              ),
            ),
            const Text('↗', style: TextStyle(fontSize: 16, color: _gold)),
          ],
        ),
      ),
    );
  }
}
