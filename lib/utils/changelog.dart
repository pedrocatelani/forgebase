import 'package:shared_preferences/shared_preferences.dart';

class ChangelogEntry {
  const ChangelogEntry(this.number, this.date);

  final int number;
  final DateTime date;

  String get key => 'NEWS.E${number.toString().padLeft(2, '0')}';
  String get titleKey => '$key.TITLE';
  String get textKey => '$key.TEXT';
}

final List<ChangelogEntry> changelog = [
  ChangelogEntry(12, DateTime(2026, 12, 18)),
  ChangelogEntry(11, DateTime(2026, 12, 18)),
  ChangelogEntry(10, DateTime(2026, 12, 15)),
  ChangelogEntry(9, DateTime(2026, 12, 14)),
  ChangelogEntry(8, DateTime(2026, 12, 6)),
  ChangelogEntry(7, DateTime(2026, 12, 6)),
  ChangelogEntry(6, DateTime(2026, 12, 5)),
  ChangelogEntry(5, DateTime(2026, 12, 5)),
  ChangelogEntry(4, DateTime(2026, 12, 4)),
  ChangelogEntry(3, DateTime(2026, 12, 4)),
  ChangelogEntry(2, DateTime(2026, 12, 4)),
  ChangelogEntry(1, DateTime(2026, 12, 4)),
];

int get latestChangelogNumber => changelog.first.number;

bool hasUnseenChangelog(int lastSeen, {List<ChangelogEntry>? entries}) {
  final list = entries ?? changelog;
  return list.isNotEmpty && list.first.number > lastSeen;
}

const newsSeenKey = 'news_last_seen';

Future<int> lastSeenNews() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(newsSeenKey) ?? 0;
  } catch (_) {
    return 0;
  }
}

Future<void> markNewsSeen() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(newsSeenKey, latestChangelogNumber);
  } catch (_) {}
}
