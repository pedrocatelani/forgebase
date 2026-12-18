import 'package:flutter/material.dart';
import 'package:forgebase/theme/forge_theme.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

const _gold = Color(0xFFC9A24A);
const _goldLine = Color(0xFF5E4718);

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
      backgroundColor: context.fb.base,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 48),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _backButton(context),
              const SizedBox(height: 24),
              _intro(context),
              for (var i = 1; i <= 3; i++) _chapter(context, i),
              _quote(context),
              const SizedBox(height: 28),
              _sectionLabel(context, 'ABOUT.TEAM'),
              for (final name in _team) _teamRow(context, name),
              const SizedBox(height: 28),
              _sectionLabel(context, 'ABOUT.LINKS'),
              for (final link in _links) _linkRow(context, link.$1, link.$2),
              const SizedBox(height: 32),
              Center(
                child: Text(
                  'Fatec São José do Rio Preto',
                  style: TextStyle(fontSize: 12, color: context.fb.muted),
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
            border: Border.all(color: context.fb.divider),
          ),
          child: Icon(Icons.chevron_left, color: context.fb.text),
        ),
      ),
    );
  }

  Widget _intro(BuildContext context) {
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
              color: context.fb.title,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            translate('ABOUT.SUBTITLE'),
            style: TextStyle(fontSize: 16, color: context.fb.muted),
          ),
        ],
      ),
    );
  }

  Widget _chapter(BuildContext context, int n) {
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
                    color: context.fb.title,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  translate('ABOUT.CH${n}_META'),
                  style: TextStyle(fontSize: 12, color: context.fb.muted),
                ),
                const SizedBox(height: 8),
                Text(
                  translate('ABOUT.CH${n}_TEXT'),
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.65,
                    color: context.fb.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _quote(BuildContext context) {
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

  Widget _sectionLabel(BuildContext context, String key) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        translate(key),
        style: GoogleFonts.cinzel(fontSize: 13, letterSpacing: 3, color: _gold),
      ),
    );
  }

  Widget _teamRow(BuildContext context, String name) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.fb.divider)),
      ),
      child: Text(
        name,
        style: TextStyle(fontSize: 17, color: context.fb.text),
      ),
    );
  }

  Widget _linkRow(BuildContext context, String labelKey, String url) {
    return InkWell(
      onTap: () => _launchUrl(url),
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: context.fb.divider)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                translate(labelKey),
                style: TextStyle(fontSize: 16, color: context.fb.text),
              ),
            ),
            const Text('↗', style: TextStyle(fontSize: 16, color: _gold)),
          ],
        ),
      ),
    );
  }
}
