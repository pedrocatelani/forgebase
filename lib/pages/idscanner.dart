import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:forgebase/components/badge_icon.dart';
import 'package:forgebase/components/crystal_nav_bar.dart';
import 'package:forgebase/components/sealed_deck_widgets.dart';
import 'package:forgebase/components/tournament_widgets.dart';
import 'package:forgebase/theme/forge_theme.dart';
import 'package:forgebase/utils/badges.dart';
import 'package:forgebase/utils/tournaments.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class QRScannerScreen extends StatefulWidget {
  const QRScannerScreen({super.key});

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen> {
  NavTab _selectedTab = NavTab.settings;
  final TextEditingController idController = TextEditingController();
  SealedScanArgs? _sealed;
  bool _argsRead = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_argsRead) return;
    _argsRead = true;
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is SealedScanArgs) {
      _sealed = args;
      if (args.openManual) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _showIdDialog();
        });
      }
    }
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    idController.dispose();
    cameraController.dispose();
    super.dispose();
  }

  void _onTapChange(int index) {
    setState(() {
      _selectedTab = NavTab.values[index];
    });

    Navigator.pushNamed(context, '/${NavTab.values[index].name}');
  }

  MobileScannerController cameraController = MobileScannerController();
  String? qrCode;
  String? idDeck;

  void _goToVault(String id) {
    final sealed = _sealed;
    Navigator.pushNamed(
      context,
      "/mastervault",
      arguments: sealed == null ? id : SealedVaultArgs(id: id, sealed: sealed),
    );
  }

  Widget _sealedNote(SealedScanArgs sealed) {
    final tier = sealedTierForPlace(sealed.place);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Text(
          translate(
            'TOURNAMENT.SEALED_LINK_TEXT',
            namedArgs: {'name': sealed.name},
          ),
        ),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: sealedTierBackground(tier),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: sealedTierBorder(tier)),
          ),
          child: Row(
            spacing: 10,
            children: [
              BadgeIcon(badge: ForgeBadge.tournament, tier: tier, width: 36),
              Expanded(
                child: Text(
                  translate(sealedNoteKey(sealed.place)),
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _onDetect(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      qrCode = barcode.rawValue;
      if (qrCode != null && qrCode!.length >= 17) {
        idDeck = qrCode!.substring(qrCode!.length - 17).replaceAll('-', '');

        cameraController.stop();
        _showFoundDialog();
      }
    }
  }

  void _showFoundDialog() {
    final sealed = _sealed;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(translate('SCANNER.DECK_FOUND')),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Text(
                  translate(
                    sealed == null
                        ? 'SCANNER.DECK_FOUND_MESSAGE'
                        : 'SCANNER.DECK_FOUND_ID',
                    namedArgs: {'id': idDeck ?? ''},
                  ),
                ),
                if (sealed != null) _sealedNote(sealed),
              ],
            ),
          ),
          actions: [
            TextButton(
              style: FilledButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: 25, vertical: 8),
                backgroundColor: context.fb.action,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                foregroundColor: Colors.white,
              ),
              child: Text(translate('COMMON.RETURN')),
              onPressed: () {
                Navigator.of(context).pop();

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(translate('SCANNER.DECK_NOT_ADDED')),
                    duration: Duration(seconds: 2),
                  ),
                );

                cameraController.start();
              },
            ),
            TextButton(
              style: FilledButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: 25, vertical: 8),
                backgroundColor: context.fb.action,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                foregroundColor: Colors.white,
              ),
              child: Text(translate('COMMON.ADD')),
              onPressed: () => _goToVault(idDeck.toString()),
            ),
          ],
        );
      },
    );
  }

  void _showIdDialog() {
    cameraController.stop();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        final screenWidth = MediaQuery.of(context).size.width;
        final screenHeight = MediaQuery.of(context).size.height;

        return AlertDialog(
          title: Text(translate('SCANNER.WRITE_ID_TITLE')),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: SizedBox(
            width: screenWidth * 0.15,
            height: screenHeight * 0.07,
            child: TextField(
              controller: idController,
              decoration: InputDecoration(
                hintText: translate('SCANNER.WRITE_ID_HINT'),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              // ignore: sort_child_properties_last
              child: Text(translate('COMMON.RETURN')),
              style: FilledButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                backgroundColor: context.fb.action,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                Navigator.of(context).pop();

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(translate('SCANNER.DECK_NOT_ADDED')),
                    duration: Duration(seconds: 2),
                  ),
                );
                cameraController.start();
              },
            ),
            TextButton(
              // ignore: sort_child_properties_last
              child: Text(translate('COMMON.ADD')),
              style: FilledButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: 25, vertical: 8),
                backgroundColor: context.fb.action,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                foregroundColor: Colors.white,
              ),
              onPressed: () => _goToVault(idController.text.trim()),
            ),
          ],
        );
      },
    );
  }

  Widget _sealedHeader(SealedScanArgs sealed) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            context.fb.base.withValues(alpha: 0.9),
            context.fb.base.withValues(alpha: 0),
          ],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 16, 24),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TBackButton(tooltip: translate('COMMON.BACK')),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      translate('TOURNAMENT.SEALED_SCAN_TITLE'),
                      style: titleStyle(18, context.fb.title),
                    ),
                    Text(
                      translate(
                        'TOURNAMENT.SEALED_SCAN_SUBTITLE',
                        namedArgs: {'name': sealed.name},
                      ),
                      style: TextStyle(
                        fontSize: 13,
                        color: context.fb.muted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      translate('TOURNAMENT.SEALED_SCAN_HINT'),
                      style: TextStyle(
                        fontSize: 13,
                        color: context.fb.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sealed = _sealed;
    return Scaffold(
      body: Stack(
        children: [
          MobileScanner(controller: cameraController, onDetect: _onDetect),
          if (sealed != null)
            Positioned(top: 0, left: 0, right: 0, child: _sealedHeader(sealed)),
          if (sealed == null)
            Positioned(top: 40, right: 20, child: _idButton())
          else
            Positioned(
              bottom: 40 + MediaQuery.paddingOf(context).bottom,
              left: 0,
              right: 0,
              child: Center(child: _idButton()),
            ),
        ],
      ),
      extendBody: true,
      bottomNavigationBar:
          sealed != null
              ? null
              : ForgebaseCrystalNavigationBar(
                currentIndex: NavTab.values.indexOf(_selectedTab),
                onTap: _onTapChange,
              ),
    );
  }

  Widget _idButton() {
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 15),
        backgroundColor: context.fb.action,
      ),
      onPressed: _showIdDialog,
      icon: Icon(Icons.edit),
      label: Text(translate('SCANNER.ID')),
    );
  }
}
