import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:forgebase/components/background.dart';
import 'package:forgebase/components/crystal_nav_bar.dart';
import 'package:forgebase/utils/_auth_services.dart';
import 'package:forgebase/utils/_firebase_collections.dart';
import 'package:forgebase/utils/language.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:google_fonts/google_fonts.dart';

enum _SelectedTab { home, user, settings }

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  User? user = FirebaseAuth.instance.currentUser;
  final AuthService authService = AuthService();
  final database = FirebaseColletion();

  var txtApiKey = TextEditingController();
  String selectedLanguage = defaultLanguageCode;
  bool _hasUserSelectedLanguage = false;
  bool _isSavingLanguage = false;
  bool _isAdmin = false;
  int _newFeedbacks = 0;

  @override
  void initState() {
    super.initState();

    if (user != null) {
      database.getApiKey(user!.email!).then((value) {
        if (!mounted) return;
        setState(() {
          txtApiKey.text = value;
        });
      });
      _loadAdmin();
      database.getUserLanguage(user!.email!).then((value) {
        if (!mounted) return;
        if (_hasUserSelectedLanguage) return;
        setState(() {
          selectedLanguage = value;
        });
        context.setLocale(localeFromLanguageCode(value));
      });
    }
  }

  Future<void> _loadAdmin() async {
    try {
      final admin = await database.isAdmin(user!.email!);
      if (!mounted || !admin) return;
      setState(() => _isAdmin = true);
      await _loadNewFeedbacks();
    } catch (_) {}
  }

  Future<void> _loadNewFeedbacks() async {
    try {
      final count = await database.countFeedbacks(status: 'new');
      if (!mounted) return;
      setState(() => _newFeedbacks = count);
    } catch (_) {}
  }

  Future<void> _openAdminFeedbacks() async {
    await Navigator.pushNamed(context, '/admin/feedbacks');
    if (mounted) _loadNewFeedbacks();
  }

  Widget _filledButton({
    required IconData icon,
    required Color iconColor,
    required String label,
    required VoidCallback onPressed,
    int badge = 0,
  }) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(double.infinity, 60),
        backgroundColor: const Color(0xFF39364B),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 10,
        children: [
          Icon(icon, color: iconColor, size: 22),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (badge > 0)
            Container(
              constraints: const BoxConstraints(minWidth: 24),
              height: 24,
              padding: const EdgeInsets.symmetric(horizontal: 7),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFFFB800),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$badge',
                style: const TextStyle(
                  color: Color(0xFF1C1B22),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _changeLanguage(String code) async {
    if (user?.email == null || _isSavingLanguage) return;

    final previousLanguage = selectedLanguage;
    final nextLanguage = normalizeLanguageCode(code);
    if (nextLanguage == previousLanguage) return;

    _hasUserSelectedLanguage = true;

    setState(() {
      selectedLanguage = nextLanguage;
      _isSavingLanguage = true;
    });

    try {
      await database.updateUserLanguage(user!.email!, nextLanguage);
      if (!mounted) return;
      await context.setLocale(localeFromLanguageCode(nextLanguage));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        selectedLanguage = previousLanguage;
      });
      await context.setLocale(localeFromLanguageCode(previousLanguage));
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(translate('AUTH.REGISTER_ERROR'))));
    } finally {
      if (mounted) {
        setState(() {
          _isSavingLanguage = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    _SelectedTab _selectedTab = _SelectedTab.settings;

    void _onTapChange(int index) {
      setState(() {
        _selectedTab = _SelectedTab.values[index];
      });

      Navigator.pushNamed(context, '/${_SelectedTab.values[index].name}');
    }

    return Scaffold(
      body: SingleChildScrollView(
        child: Stack(
          children: [
            CustomBackground(),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                spacing: 16,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 80),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      translate('SETTINGS.TITLE'),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cinzel(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                      ),
                    ),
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
                        value: selectedLanguage,
                        onChanged:
                            _isSavingLanguage
                                ? null
                                : (String? code) async {
                                  if (code == null) return;
                                  await _changeLanguage(code);
                                },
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
                      ),
                    ),
                  ),
                  _filledButton(
                    icon: Icons.chat_bubble_outline,
                    iconColor: const Color(0xFFFFB800),
                    label: translate('SETTINGS.SEND_FEEDBACK'),
                    onPressed: () => Navigator.pushNamed(context, '/feedback'),
                  ),
                  if (_isAdmin)
                    _filledButton(
                      icon: Icons.verified_user_outlined,
                      iconColor: const Color(0xFFB692F6),
                      label: translate('SETTINGS.RECEIVED_FEEDBACKS'),
                      badge: _newFeedbacks,
                      onPressed: _openAdminFeedbacks,
                    ),
                  ElevatedButton(
                    onPressed:
                        () => Navigator.pushReplacementNamed(context, '/about'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: Size(double.infinity, 60),
                      backgroundColor: Color.fromARGB(0, 255, 255, 255),
                      shadowColor: Color.fromARGB(0, 255, 255, 255),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 8,
                      children: [
                        Icon(Icons.help_outline),
                        Text(
                          translate('SETTINGS.ABOUT_US'),
                          style: TextStyle(fontSize: 18),
                        ),
                      ],
                    ),
                  ),
                  Container(height: 50),
                ],
              ),
            ),
          ],
        ),
      ),
      extendBody: true,
      bottomNavigationBar: ForgebaseCrystalNavigationBar(
        currentIndex: _SelectedTab.values.indexOf(_selectedTab),
        onTap: _onTapChange,
      ),
    );
  }
}
