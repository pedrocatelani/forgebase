import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:forgebase/components/background.dart';
import 'package:forgebase/components/password_field.dart';
import 'package:forgebase/theme/forge_theme.dart';
import 'package:forgebase/utils/_auth_services.dart';
import 'package:forgebase/utils/language.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

class CompleteProfilePage extends StatefulWidget {
  const CompleteProfilePage({super.key});

  @override
  State<CompleteProfilePage> createState() => _CompleteProfilePageState();
}

class _CompleteProfilePageState extends State<CompleteProfilePage> {
  static const _dokUrl = 'https://decksofkeyforge.com/';

  final AuthService _authService = AuthService();
  final TextEditingController _txtName = TextEditingController(
    text: FirebaseAuth.instance.currentUser?.displayName ?? '',
  );
  final TextEditingController _txtApiKey = TextEditingController();
  String _selectedLanguage = defaultLanguageCode;
  bool _isSaving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _selectedLanguage = languageCodeFromLocale(context.locale);
  }

  @override
  void dispose() {
    _txtName.dispose();
    _txtApiKey.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    final ok = await _authService.completeProfile(
      _txtName.text,
      _txtApiKey.text,
      _selectedLanguage,
      context,
    );
    if (mounted && !ok) setState(() => _isSaving = false);
  }

  void _showInstructions() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(translate('REGISTER.HOW_TO_GET_API_KEY')),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  for (var i = 1; i <= 8; i++)
                    Text(translate('register.instructions.steps.$i')),
                  InkWell(
                    onTap: () => launchUrl(Uri.parse(_dokUrl)),
                    child: const Text(
                      _dokUrl,
                      style: TextStyle(
                        color: Colors.blue,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(translate('COMMON.OK')),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = FirebaseAuth.instance.currentUser?.email ?? '';

    return SafeArea(
      child: Scaffold(
        body: Stack(
          children: [
            CustomBackground(),
            Container(
              margin: const EdgeInsets.all(20),
              child: SingleChildScrollView(
                child: Column(
                  spacing: 20,
                  children: [
                    Image.asset(
                      'assets/ForgeBase.png',
                      width: 300,
                      height: 200,
                    ),
                    Text(
                      translate('AUTH.COMPLETE_PROFILE_TITLE'),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cinzel(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      translate('AUTH.COMPLETE_PROFILE_HINT'),
                      textAlign: TextAlign.center,
                    ),
                    if (email.isNotEmpty)
                      Text(
                        email,
                        style: TextStyle(color: context.fb.primary),
                      ),
                    TextField(
                      controller: _txtName,
                      enabled: !_isSaving,
                      decoration: InputDecoration(
                        hintText: translate('AUTH.USERNAME'),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: PasswordField(
                            controller: _txtApiKey,
                            decoration: InputDecoration(
                              hintText: translate('AUTH.API_KEY'),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(22),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(100),
                            ),
                          ),
                          onPressed: _showInstructions,
                          child: const Icon(Icons.question_mark, size: 20),
                        ),
                      ],
                    ),
                    InputDecorator(
                      decoration: InputDecoration(
                        label: Text(translate('EDIT_USER.LANGUAGE')),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          value: _selectedLanguage,
                          items: [
                            DropdownMenuItem(
                              value: 'pt-BR',
                              child: Text(translate('LANGUAGES.PT')),
                            ),
                            DropdownMenuItem(
                              value: 'en',
                              child: Text(translate('LANGUAGES.EN')),
                            ),
                            DropdownMenuItem(
                              value: 'es',
                              child: Text(translate('LANGUAGES.ES')),
                            ),
                          ],
                          onChanged:
                              _isSaving
                                  ? null
                                  : (String? code) async {
                                    if (code == null) return;
                                    setState(() {
                                      _selectedLanguage = normalizeLanguageCode(
                                        code,
                                      );
                                    });
                                    await context.setLocale(
                                      localeFromLanguageCode(_selectedLanguage),
                                    );
                                  },
                        ),
                      ),
                    ),
                    ElevatedButton(
                      onPressed: _isSaving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 56),
                      ),
                      child:
                          _isSaving
                              ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                              : Text(
                                translate('COMMON.SAVE'),
                                style: const TextStyle(fontSize: 18),
                              ),
                    ),
                    TextButton.icon(
                      onPressed:
                          _isSaving ? null : () => _authService.logout(context),
                      icon: const Icon(Icons.logout),
                      label: Text(translate('EDIT_USER.LOGOUT')),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
