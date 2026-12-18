import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:forgebase/components/background.dart';
import 'package:forgebase/components/crystal_nav_bar.dart';
import 'package:forgebase/components/star_aember_icon.dart';
import 'package:forgebase/pages/themes.dart';
import 'package:forgebase/theme/forge_theme.dart';
import 'package:forgebase/theme/theme_controller.dart';
import 'package:forgebase/utils/_auth_services.dart';
import 'package:forgebase/utils/_firebase_collections.dart';
import 'package:forgebase/utils/changelog.dart';
import 'package:forgebase/utils/language.dart';
import 'package:forgebase/utils/star_aember_service.dart';
import 'package:forgebase/utils/translate.dart';
import 'package:google_fonts/google_fonts.dart';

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
  int? _balance;
  bool _hasNews = false;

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
      _loadBalance();
      database.getUserLanguage(user!.email!).then((value) {
        if (!mounted) return;
        if (_hasUserSelectedLanguage) return;
        setState(() {
          selectedLanguage = value;
        });
        context.setLocale(localeFromLanguageCode(value));
      });
    }
    _loadNews();
  }

  Future<void> _loadBalance() async {
    try {
      final summary = await StarAemberService().summary();
      if (!mounted) return;
      setState(() => _balance = summary.available);
    } catch (_) {}
  }

  Future<void> _loadNews() async {
    final seen = await lastSeenNews();
    if (!mounted) return;
    setState(() => _hasNews = hasUnseenChangelog(seen));
  }

  Future<void> _openThemes() async {
    await Navigator.pushNamed(context, '/themes');
    if (mounted) _loadBalance();
  }

  Future<void> _openNews() async {
    await Navigator.pushNamed(context, '/news');
    if (mounted) _loadNews();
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

  Widget _menuTile({
    required Widget icon,
    required String title,
    required VoidCallback onPressed,
    String? subtitle,
    Widget? trailing,
  }) {
    final fb = context.fb;
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(double.infinity, 64),
        backgroundColor: fb.btn,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      ),
      child: Row(
        spacing: 12,
        children: [
          icon,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: fb.muted),
                  ),
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _newPill() {
    final fb = context.fb;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: fb.secondary,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        translate('SETTINGS.NEW'),
        style: TextStyle(
          color: fb.base,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _filledButton({
    required IconData icon,
    required Color iconColor,
    required String label,
    required VoidCallback onPressed,
    int badge = 0,
  }) {
    final fb = context.fb;
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(double.infinity, 60),
        backgroundColor: fb.btn,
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
                color: fb.secondary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$badge',
                style: TextStyle(
                  color: fb.base,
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
    NavTab _selectedTab = NavTab.settings;

    void _onTapChange(int index) {
      setState(() {
        _selectedTab = NavTab.values[index];
      });

      Navigator.pushNamed(context, '/${NavTab.values[index].name}');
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
                  _menuTile(
                    icon: Icon(
                      Icons.palette_outlined,
                      color: context.fb.primary,
                      size: 24,
                    ),
                    title: translate('SETTINGS.THEMES'),
                    subtitle: themeName(ThemeController.instance.current),
                    trailing:
                        _balance == null
                            ? null
                            : StarAemberChip(amount: _balance!),
                    onPressed: _openThemes,
                  ),
                  _menuTile(
                    icon: Icon(
                      Icons.star_outline_rounded,
                      color: context.fb.secondary,
                      size: 24,
                    ),
                    title: translate('SETTINGS.NEWS'),
                    trailing: _hasNews ? _newPill() : null,
                    onPressed: _openNews,
                  ),
                  _filledButton(
                    icon: Icons.chat_bubble_outline,
                    iconColor: context.fb.secondary,
                    label: translate('SETTINGS.SEND_FEEDBACK'),
                    onPressed: () => Navigator.pushNamed(context, '/feedback'),
                  ),
                  if (_isAdmin)
                    _filledButton(
                      icon: Icons.verified_user_outlined,
                      iconColor: context.fb.primary,
                      label: translate('SETTINGS.RECEIVED_FEEDBACKS'),
                      badge: _newFeedbacks,
                      onPressed: _openAdminFeedbacks,
                    ),
                  ElevatedButton(
                    onPressed:
                        () => Navigator.pushReplacementNamed(context, '/about'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: Size(double.infinity, 60),
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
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
        currentIndex: NavTab.values.indexOf(_selectedTab),
        onTap: _onTapChange,
      ),
    );
  }
}
