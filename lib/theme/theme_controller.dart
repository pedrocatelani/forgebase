import 'package:flutter/foundation.dart';
import 'package:forgebase/theme/forge_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeController {
  ThemeController._();

  static final ThemeController instance = ThemeController._();
  static const cacheKey = 'house_theme';

  final ValueNotifier<HouseTheme> notifier = ValueNotifier(HouseTheme.padrao);

  HouseTheme get current => notifier.value;

  Future<void> loadCached() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      notifier.value = HouseTheme.fromId(prefs.getString(cacheKey));
    } catch (_) {
      notifier.value = HouseTheme.padrao;
    }
  }

  Future<void> apply(HouseTheme theme) async {
    notifier.value = theme;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(cacheKey, theme.id);
    } catch (_) {}
  }

  Future<void> reset() async {
    notifier.value = HouseTheme.padrao;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(cacheKey);
    } catch (_) {}
  }
}
