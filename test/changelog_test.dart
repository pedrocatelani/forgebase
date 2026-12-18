import 'package:flutter_test/flutter_test.dart';
import 'package:forgebase/utils/changelog.dart';

void main() {
  test('changelog vai da spec mais nova para a mais antiga, sem lacunas', () {
    final numbers = changelog.map((e) => e.number).toList();
    expect(numbers, List.generate(12, (i) => 12 - i));
    expect(latestChangelogNumber, 12);
  });

  test('datas nunca crescem ao descer a lista', () {
    for (var i = 1; i < changelog.length; i++) {
      expect(
        changelog[i].date.isAfter(changelog[i - 1].date),
        isFalse,
        reason: 'spec ${changelog[i].number}',
      );
    }
  });

  test('chaves de tradução seguem o número com dois dígitos', () {
    expect(changelog.first.titleKey, 'NEWS.E12.TITLE');
    expect(changelog.last.textKey, 'NEWS.E01.TEXT');
  });

  test('selo "Novo" só enquanto a última entrada não foi vista', () {
    expect(hasUnseenChangelog(0), isTrue);
    expect(hasUnseenChangelog(11), isTrue);
    expect(hasUnseenChangelog(12), isFalse);
    expect(hasUnseenChangelog(13), isFalse);
    expect(hasUnseenChangelog(0, entries: []), isFalse);
  });
}
