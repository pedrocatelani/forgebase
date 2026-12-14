import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Set<String> _keys(Object? node, [String prefix = '']) {
  if (node is Map) {
    return {
      for (final entry in node.entries)
        ..._keys(
          entry.value,
          prefix.isEmpty ? '${entry.key}' : '$prefix.${entry.key}',
        ),
    };
  }
  return {prefix};
}

Set<String> _load(String locale) {
  final text = File('assets/translations/$locale.json').readAsStringSync();
  return _keys(jsonDecode(text.replaceFirst('﻿', '')));
}

void main() {
  test('translation files have identical key sets', () {
    final reference = _load('pt-BR');
    expect(reference, isNotEmpty);
    for (final locale in ['en', 'es']) {
      final keys = _load(locale);
      expect(reference.difference(keys), isEmpty, reason: 'missing in $locale');
      expect(keys.difference(reference), isEmpty, reason: 'extra in $locale');
    }
  });

  test('retired keys are gone', () {
    for (final locale in ['pt-BR', 'en', 'es']) {
      final keys = _load(locale);
      expect(keys, isNot(contains('USER.CHAINS')));
      expect(keys, isNot(contains('HOME.CLEAR_SEARCH')));
    }
  });
}
