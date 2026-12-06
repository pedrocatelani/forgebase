import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:forgebase/components/background.dart';
import 'package:forgebase/pages/admin_feedbacks.dart';
import 'package:forgebase/utils/_firebase_collections.dart';
import 'package:forgebase/utils/feedback_category.dart';
import 'package:forgebase/utils/language.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

class AdminFeedbackDetailPage extends StatefulWidget {
  const AdminFeedbackDetailPage({super.key});

  @override
  State<AdminFeedbackDetailPage> createState() =>
      _AdminFeedbackDetailPageState();
}

class _AdminFeedbackDetailPageState extends State<AdminFeedbackDetailPage> {
  final database = FirebaseColletion();
  String? _id;
  Map<String, dynamic>? _data;
  bool _isLoading = true;
  bool _hasError = false;
  bool _isUpdating = false;
  Uint8List? _authorImage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_id != null) return;
    final args = ModalRoute.of(context)?.settings.arguments;
    _id = args is Map ? args['id']?.toString() : null;
    _init();
  }

  Future<void> _init() async {
    final email = FirebaseAuth.instance.currentUser?.email;
    bool admin = false;
    if (email != null) {
      try {
        admin = await database.isAdmin(email);
      } catch (_) {}
    }
    if (!mounted) return;
    if (!admin || _id == null) {
      Navigator.pushReplacementNamed(context, '/settings');
      return;
    }
    await _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });
    try {
      final data = await database.getFeedback(_id!);
      if (!mounted) return;
      setState(() {
        _data = data;
        _hasError = data == null;
        _isLoading = false;
      });
      _loadAuthorImage(data?['user_email']?.toString() ?? '');
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _hasError = true;
        _isLoading = false;
      });
    }
  }

  Future<void> _loadAuthorImage(String email) async {
    try {
      final image = await database.getUserImage(email);
      if (!mounted || image == null) return;
      setState(() => _authorImage = image);
    } catch (_) {}
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggleStatus() async {
    if (_isUpdating || _data == null) return;
    final next = _data!['status'] == 'new' ? 'read' : 'new';
    setState(() => _isUpdating = true);
    try {
      await database.setFeedbackStatus(_id!, next);
      if (!mounted) return;
      setState(() => _data = {..._data!, 'status': next});
    } catch (_) {
      if (!mounted) return;
      _snack(translate('FEEDBACK.UPDATE_ERROR'));
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  Future<void> _copyEmail(String email) async {
    await Clipboard.setData(ClipboardData(text: email));
    if (!mounted) return;
    _snack(translate('FEEDBACK.EMAIL_COPIED'));
  }

  Future<void> _reply(String email) async {
    final uri = Uri(scheme: 'mailto', path: email);
    var opened = false;
    try {
      opened = await launchUrl(uri);
    } catch (_) {}
    if (!opened && mounted) _snack(translate('FEEDBACK.MAIL_ERROR'));
  }

  String _initials(String name, String email) {
    final source = name.trim().isEmpty ? email : name.trim();
    final parts = source.split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return '?';
    final letters =
        parts.length == 1
            ? parts.first.characters.take(2).toString()
            : parts.first.characters.first + parts.last.characters.first;
    return letters.toUpperCase();
  }

  String _languageLabel(String? code) {
    switch (normalizeLanguageCode(code)) {
      case 'en':
        return translate('LANGUAGES.EN');
      case 'es':
        return translate('LANGUAGES.ES');
      default:
        return translate('LANGUAGES.PT');
    }
  }

  Widget _info(String labelKey, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          Text(
            translate(labelKey),
            style: const TextStyle(fontSize: 13, color: Color(0xFFB7B2C6)),
          ),
          Text(value, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }

  Widget _content() {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.only(top: 40),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final data = _data;
    if (_hasError || data == null) {
      return Padding(
        padding: const EdgeInsets.only(top: 40),
        child: Column(
          spacing: 12,
          children: [
            Text(
              translate('FEEDBACK.LOAD_ERROR'),
              style: const TextStyle(color: Color(0xFFB7B2C6)),
            ),
            OutlinedButton(
              onPressed: _load,
              child: Text(translate('FEEDBACK.RETRY')),
            ),
          ],
        ),
      );
    }

    final category = FeedbackCategory.fromValue(data['category']?.toString());
    final isNew = data['status'] == 'new';
    final name = (data['user_name'] ?? '').toString();
    final email = (data['user_email'] ?? '').toString();
    final created = data['created_at'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Row(
          spacing: 8,
          children: [
            CategoryBadge(category: category),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: isNew ? const Color(0xFFFFB800) : null,
                border:
                    isNew ? null : Border.all(color: const Color(0xFF6E6A80)),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                translate(
                  isNew ? 'FEEDBACK.STATUS_NEW' : 'FEEDBACK.STATUS_READ',
                ),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color:
                      isNew ? const Color(0xFF1C1B22) : const Color(0xFFD4CFE2),
                ),
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF2A2930),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            spacing: 12,
            children: [
              Row(
                spacing: 12,
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: const Color(0xFF39364B),
                    backgroundImage:
                        _authorImage != null
                            ? MemoryImage(_authorImage!)
                            : null,
                    onBackgroundImageError:
                        _authorImage != null
                            ? (_, _) => setState(() => _authorImage = null)
                            : null,
                    child:
                        _authorImage == null
                            ? Text(
                              _initials(name, email),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFB692F6),
                              ),
                            )
                            : null,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        if (name.isNotEmpty)
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        Text(
                          email,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFFB7B2C6),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: translate('FEEDBACK.COPY_EMAIL'),
                    onPressed: () => _copyEmail(email),
                    icon: const Icon(
                      Icons.copy_outlined,
                      size: 20,
                      color: Color(0xFFB692F6),
                    ),
                  ),
                ],
              ),
              Row(
                spacing: 8,
                children: [
                  _info(
                    'FEEDBACK.SENT_AT',
                    created is Timestamp
                        ? formatFeedbackDate(created.toDate())
                        : '-',
                  ),
                  _info(
                    'FEEDBACK.APP_LANGUAGE',
                    _languageLabel(data['language']?.toString()),
                  ),
                ],
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Text(
              translate('FEEDBACK.MESSAGE'),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Color(0xFFB692F6),
                letterSpacing: 0.5,
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF2A2930),
                borderRadius: BorderRadius.circular(18),
              ),
              child: SelectableText(
                (data['message'] ?? '').toString(),
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: Color(0xFFECE8F5),
                ),
              ),
            ),
          ],
        ),
        ElevatedButton(
          onPressed: _isUpdating ? null : _toggleStatus,
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(double.infinity, 60),
            backgroundColor: const Color(0xFF8A109F),
            foregroundColor: Colors.white,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 10,
            children: [
              if (_isUpdating)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              else
                Icon(isNew ? Icons.check : Icons.markunread_outlined, size: 20),
              Text(
                translate(isNew ? 'FEEDBACK.MARK_READ' : 'FEEDBACK.MARK_NEW'),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        OutlinedButton.icon(
          onPressed: email.isEmpty ? null : () => _reply(email),
          icon: const Icon(Icons.mail_outline, size: 20),
          label: Text(
            translate('FEEDBACK.REPLY_EMAIL'),
            style: const TextStyle(fontSize: 16),
          ),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 52),
            foregroundColor: Colors.white,
            side: const BorderSide(color: Color(0xFF6E6A80)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          translate('FEEDBACK.DETAIL_TITLE'),
          style: GoogleFonts.cinzel(fontSize: 22, fontWeight: FontWeight.w700),
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: CustomBackground()),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: _content(),
            ),
          ),
        ],
      ),
    );
  }
}
