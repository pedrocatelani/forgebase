import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:forgebase/components/background.dart';
import 'package:forgebase/utils/_firebase_collections.dart';
import 'package:forgebase/utils/feedback_category.dart';
import 'package:forgebase/utils/language.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:google_fonts/google_fonts.dart';

class FeedbackPage extends StatefulWidget {
  const FeedbackPage({super.key});

  @override
  State<FeedbackPage> createState() => _FeedbackPageState();
}

class _FeedbackPageState extends State<FeedbackPage> {
  static const _minLength = 10;
  static const _maxLength = 1000;
  static const _cooldown = Duration(seconds: 60);

  final database = FirebaseColletion();
  final _controller = TextEditingController();
  FeedbackCategory _category = FeedbackCategory.suggestion;
  bool _isSending = false;
  DateTime? _lastSent;

  bool get _isValid => _controller.text.trim().length >= _minLength;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _send() async {
    if (_isSending || !_isValid) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user?.email == null) return;

    final last = _lastSent;
    if (last != null && DateTime.now().difference(last) < _cooldown) {
      _snack(translate('FEEDBACK.WAIT'));
      return;
    }

    setState(() => _isSending = true);
    try {
      await database.sendFeedback(
        userEmail: user!.email!,
        userName: user.displayName ?? '',
        category: _category.value,
        message: _controller.text,
        language: languageCodeFromLocale(Localizations.localeOf(context)),
      );
      if (!mounted) return;
      _lastSent = DateTime.now();
      _controller.clear();
      _snack(translate('FEEDBACK.SENT'));
    } catch (_) {
      if (!mounted) return;
      _snack(translate('FEEDBACK.SEND_ERROR'));
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Widget _sectionLabel(String key) {
    return Text(
      translate(key),
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: Color(0xFFB692F6),
        letterSpacing: 0.5,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final enabled = _isValid && !_isSending;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          translate('FEEDBACK.TITLE'),
          style: GoogleFonts.cinzel(fontSize: 22, fontWeight: FontWeight.w700),
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: CustomBackground()),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 20,
                children: [
                  Text(
                    translate('FEEDBACK.INTRO'),
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.45,
                      color: Color(0xFFE4DDF5),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 10,
                    children: [
                      _sectionLabel('FEEDBACK.TYPE'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final c in FeedbackCategory.values)
                            ChoiceChip(
                              label: Text(translate(c.labelKey)),
                              selected: _category == c,
                              onSelected: (_) => setState(() => _category = c),
                              showCheckmark: false,
                              selectedColor: const Color(0xFFB692F6),
                              backgroundColor: Colors.transparent,
                              side: BorderSide(
                                color:
                                    _category == c
                                        ? const Color(0xFFB692F6)
                                        : const Color(0xFF6E6A80),
                              ),
                              labelStyle: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color:
                                    _category == c
                                        ? const Color(0xFF1C1B22)
                                        : Colors.white,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(22),
                              ),
                              materialTapTargetSize:
                                  MaterialTapTargetSize.padded,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 10,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 10,
                    children: [
                      _sectionLabel('FEEDBACK.MESSAGE'),
                      TextField(
                        controller: _controller,
                        enabled: !_isSending,
                        minLines: 6,
                        maxLines: 6,
                        maxLength: _maxLength,
                        decoration: InputDecoration(
                          hintText: translate('FEEDBACK.HINT'),
                          helperText: translate('FEEDBACK.MIN_LENGTH'),
                          filled: true,
                          fillColor: const Color(
                            0xFF1C1B22,
                          ).withValues(alpha: 0.6),
                          counterText: '${_controller.text.length}/$_maxLength',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(22),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2A2930),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 10,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 1),
                          child: Icon(
                            Icons.info_outline,
                            size: 18,
                            color: Color(0xFFB692F6),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            translate('FEEDBACK.PRIVACY'),
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: Color(0xFFD4CFE2),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: enabled ? _send : null,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 60),
                      backgroundColor: const Color(0xFF8A109F),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFF4A4558),
                      disabledForegroundColor: const Color(0xFFB7B2C6),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 10,
                      children: [
                        if (_isSending)
                          const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        else
                          const Icon(Icons.send_outlined, size: 20),
                        Text(
                          translate(
                            _isSending ? 'FEEDBACK.SENDING' : 'COMMON.SEND',
                          ),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
