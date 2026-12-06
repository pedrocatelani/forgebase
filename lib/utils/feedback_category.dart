import 'package:flutter/material.dart';

enum FeedbackCategory {
  suggestion(
    'SUGGESTION',
    'FEEDBACK.CATEGORY_SUGGESTION',
    Icons.lightbulb_outline,
    Color(0xFFB692F6),
  ),
  improvement(
    'IMPROVEMENT',
    'FEEDBACK.CATEGORY_IMPROVEMENT',
    Icons.trending_up,
    Color(0xFF80D8C3),
  ),
  criticism(
    'CRITICISM',
    'FEEDBACK.CATEGORY_CRITICISM',
    Icons.thumb_down_outlined,
    Color(0xFFFFB800),
  ),
  bug(
    'BUG',
    'FEEDBACK.CATEGORY_BUG',
    Icons.bug_report_outlined,
    Color(0xFFFF8A80),
  ),
  other(
    'OTHER',
    'FEEDBACK.CATEGORY_OTHER',
    Icons.more_horiz,
    Color(0xFFC9C5D6),
  );

  final String value;
  final String labelKey;
  final IconData icon;
  final Color color;

  const FeedbackCategory(this.value, this.labelKey, this.icon, this.color);

  static FeedbackCategory fromValue(String? value) {
    return FeedbackCategory.values.firstWhere(
      (c) => c.value == value,
      orElse: () => FeedbackCategory.other,
    );
  }
}

String formatFeedbackDate(DateTime date) {
  String two(int n) => n.toString().padLeft(2, '0');
  final d = date.toLocal();
  return '${two(d.day)}/${two(d.month)}/${d.year}, ${two(d.hour)}:${two(d.minute)}';
}
