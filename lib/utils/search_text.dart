const _accents = {
  'à': 'a',
  'á': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'å': 'a',
  'ç': 'c',
  'è': 'e',
  'é': 'e',
  'ê': 'e',
  'ë': 'e',
  'ì': 'i',
  'í': 'i',
  'î': 'i',
  'ï': 'i',
  'ñ': 'n',
  'ò': 'o',
  'ó': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ù': 'u',
  'ú': 'u',
  'û': 'u',
  'ü': 'u',
  'ý': 'y',
  'ÿ': 'y',
};

const maxPrefixLength = 20;
const maxPrefixes = 200;

String normalizeSearch(String text) {
  final buffer = StringBuffer();
  for (final char in text.toLowerCase().split('')) {
    buffer.write(_accents[char] ?? char);
  }
  return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

String truncateRunes(String text, int max) {
  final runes = text.runes;
  if (runes.length <= max) return text;
  return String.fromCharCodes(runes.take(max));
}

List<String> searchPrefixes(String name) {
  final normalized = normalizeSearch(name);
  if (normalized.isEmpty) return [];

  final prefixes = <String>{};
  for (final token in [normalized, ...normalized.split(' ')]) {
    final runes = token.runes.toList();
    final limit =
        runes.length < maxPrefixLength ? runes.length : maxPrefixLength;
    for (var length = 1; length <= limit; length++) {
      if (prefixes.length >= maxPrefixes) return prefixes.toList();
      prefixes.add(String.fromCharCodes(runes.take(length)));
    }
  }
  return prefixes.toList();
}

bool matchesSearch(String name, String term) {
  final normalizedTerm = normalizeSearch(term);
  if (normalizedTerm.isEmpty) return false;
  final normalizedName = normalizeSearch(name);
  if (normalizedName.startsWith(normalizedTerm)) return true;
  return normalizedName
      .split(' ')
      .any((word) => word.startsWith(normalizedTerm));
}
