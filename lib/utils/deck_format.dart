import 'dart:math';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class DeckColors {
  static const ink = Color(0xFF1B1020);
  static const surface = Color(0xFF2A2930);
  static const surfaceSunken = Color(0xFF25232D);
  static const textPrimary = Color(0xFFECEAF2);
  static const textTitle = Color(0xFFF6EEDB);
  static const textMuted = Color(0xFFA9A4BC);
  static const positive = Color(0xFF8EE07E);
  static const negative = Color(0xFFFF8A73);
}

String houseAsset(String name) {
  final slug = name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  return 'assets/houses/$slug.png';
}

String formatExpansion(String expansion) => expansion.replaceAll('_', ' ');

String formatStat(BuildContext context, num value, {int decimals = 0}) {
  final text = value.toStringAsFixed(decimals);
  return context.locale.languageCode == 'en' ? text : text.replaceAll('.', ',');
}

({Color color, Color shadow}) sasTier(num sas) {
  if (sas >= 75) return (color: Color(0xFFF7C548), shadow: Color(0xFFC7861E));
  if (sas >= 60) return (color: Color(0xFFB692F6), shadow: Color(0xFF5A3BA8));
  return (color: Color(0xFFA9A4BC), shadow: Color(0xFF6F6A82));
}

int topPercent(num percentile) => max(1, (100 - percentile).round());

num numField(Map<dynamic, dynamic> data, String key) {
  final value = data[key];
  return value is num ? value : 0;
}
