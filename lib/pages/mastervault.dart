import 'package:carousel_slider/carousel_slider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:forgebase/utils/_firebase_collections.dart';
import 'package:forgebase/utils/dok_api.dart';
import 'package:forgebase/utils/tournaments.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:webview_flutter/webview_flutter.dart';

class MasterVault extends StatefulWidget {
  const MasterVault({super.key});

  @override
  State<MasterVault> createState() => _MasterVaultState();
}

class _MasterVaultState extends State<MasterVault> {
  User? user = FirebaseAuth.instance.currentUser;
  final FirebaseColletion database = FirebaseColletion();
  bool _isSavingDeck = false;

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _close(String deckId) {
    Clipboard.setData(ClipboardData(text: deckId)).then((_) {
      _showSnackBar(translate('MASTER_VAULT.ID_COPIED'));
    });
    setState(() {
      _showInstructions = false;
    });
  }

  Future<void> _linkSealed(String dokId, SealedScanArgs sealed) async {
    final service = TournamentService();
    final existing = await service.sealedDeck(dokId);
    if (!mounted) return;
    if (existing != null &&
        !(existing.code == sealed.code && existing.uid == user!.uid)) {
      _showSnackBar(translate('TOURNAMENT.SEALED_DECK_USED'));
      return;
    }
    final deckRef = FirebaseFirestore.instance.collection('decks').doc(dokId);
    var snapshot = await deckRef.get();
    if (!mounted) return;
    if (!snapshot.exists || snapshot.data()?['user_email'] == '') {
      final saved = await database.saveDeck(
        dokId,
        user!.email!,
        context,
        onStage: (stage) {
          if (stage == DeckFetchStage.importing && mounted) {
            _showSnackBar(translate('MASTER_VAULT.IMPORTING_ON_DOK'));
          }
        },
      );
      if (!saved || !mounted) return;
      snapshot = await deckRef.get();
    }
    final data = snapshot.data();
    final tournament = await service.getTournament(sealed.code);
    if (data == null || tournament == null) {
      throw const TournamentException('TOURNAMENT.ERROR_GENERIC');
    }
    await service.linkSealedDeck(tournament, {...data, 'vaulId': dokId});
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.popUntil(context, ModalRoute.withName('/tournament'));
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(translate('TOURNAMENT.SEALED_LINKED'))),
      );
  }

  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller =
        WebViewController()
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..loadRequest(Uri.parse('https://www.keyforgegame.com'));
  }

  bool _showInstructions = true;
  final List<String> instructionImages = [
    'assets/instructions/instruction1.jpg',
    'assets/instructions/instruction2.jpg',
    'assets/instructions/instruction3.jpg',
    'assets/instructions/instruction4.jpg',
    'assets/instructions/instruction5.jpg',
    'assets/instructions/instruction6.jpg',
    'assets/instructions/instruction7.jpg',
    'assets/instructions/instruction8.jpg',
    'assets/instructions/instruction9.jpg',
    'assets/instructions/instruction10.jpg',
  ];
  final List<String> instructionTextKeys = [
    'master_vault.instructions.steps.1',
    'master_vault.instructions.steps.2',
    'master_vault.instructions.steps.3',
    'master_vault.instructions.steps.4',
    'master_vault.instructions.steps.5',
    'master_vault.instructions.steps.6',
    'master_vault.instructions.steps.7',
    'master_vault.instructions.steps.8',
    'master_vault.instructions.steps.9',
    'master_vault.instructions.steps.10',
  ];

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments;
    final sealed = args is SealedVaultArgs ? args.sealed : null;
    final idDeck = args is SealedVaultArgs ? args.id : args as String;
    return Scaffold(
      appBar: AppBar(title: Text(translate('MASTER_VAULT.TITLE'))),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),

          if (_showInstructions)
            Container(
              color: const Color.fromARGB(37, 115, 0, 86),
              child: Center(
                child: Container(
                  width: MediaQuery.of(context).size.width * 0.9,
                  height: MediaQuery.of(context).size.height * 0.7,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        translate('MASTER_VAULT.YOUR_DECK_ID'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Color.fromARGB(255, 0, 0, 0),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SelectableText(
                        idDeck,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color.fromARGB(255, 0, 0, 0),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        translate('COMMON.INSTRUCTIONS'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 15),
                      SizedBox(
                        height: 280,
                        child: CarouselSlider.builder(
                          itemCount: instructionImages.length,
                          itemBuilder: (context, index, realIndex) {
                            return Container(
                              width: MediaQuery.of(context).size.width,
                              margin: const EdgeInsets.symmetric(
                                horizontal: 5.0,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    height: 180,
                                    child: Image.asset(
                                      instructionImages[index],
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                  const SizedBox(height: 15),
                                  Flexible(
                                    child: Text(
                                      translate(instructionTextKeys[index]),
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.black87,
                                      ),
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                          options: CarouselOptions(
                            height: 280,
                            autoPlay: true,
                            autoPlayInterval: const Duration(seconds: 4),
                            enlargeCenterPage: true,
                            viewportFraction: 0.85,
                            enableInfiniteScroll: true,
                            pauseAutoPlayOnTouch: true,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Padding(
                        padding: const EdgeInsets.only(top: 20),
                        child: ElevatedButton(
                          onPressed: () => _close(idDeck),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color.fromARGB(
                              255,
                              138,
                              16,
                              159,
                            ),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                            elevation: 2,
                          ),
                          child: Text(
                            translate('MASTER_VAULT.OK_COPY_CONTINUE'),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color.fromARGB(255, 164, 19, 255),
        onPressed: () async {
          if (_isSavingDeck) {
            return;
          }

          setState(() {
            _isSavingDeck = true;
          });

          String? url = await _controller.currentUrl();

          if (!mounted) {
            return;
          }

          if (url == null || url.length < 36) {
            setState(() {
              _isSavingDeck = false;
            });
            _showSnackBar(translate('MASTER_VAULT.INVALID_URL'));
            return;
          }

          var dokId = url.substring(url.length - 36);

          final validIdRegex = RegExp(r'^[a-zA-Z0-9-]{36}$');

          if (!validIdRegex.hasMatch(dokId)) {
            setState(() {
              _isSavingDeck = false;
            });
            _showSnackBar(translate('MASTER_VAULT.INVALID_ID'));
            return;
          }

          try {
            if (sealed != null) {
              await _linkSealed(dokId, sealed);
              return;
            }
            final deckSaved = await database.saveDeck(
              dokId,
              user!.email!,
              context,
              onStage: (stage) {
                if (stage == DeckFetchStage.importing && mounted) {
                  _showSnackBar(translate('MASTER_VAULT.IMPORTING_ON_DOK'));
                }
              },
            );

            if (!mounted) {
              return;
            }

            if (deckSaved) {
              Navigator.pushReplacementNamed(context, "/user");
            }
          } catch (error, stackTrace) {
            debugPrint('Failed to save deck $dokId: $error');
            debugPrintStack(stackTrace: stackTrace);
            if (!mounted) {
              return;
            }

            _showSnackBar(
              error is TournamentException || sealed != null
                  ? tournamentError(error)
                  : translate(
                    error is FormatException
                        ? 'MASTER_VAULT.INCOMPLETE_DECK_DATA'
                        : 'MASTER_VAULT.SAVE_ERROR',
                  ),
            );
          } finally {
            if (mounted) {
              setState(() {
                _isSavingDeck = false;
              });
            }
          }
        },
        child:
            _isSavingDeck
                ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
                : const Icon(Icons.save),
      ),
    );
  }
}
