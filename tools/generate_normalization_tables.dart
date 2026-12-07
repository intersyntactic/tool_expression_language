import 'dart:io';

const _unicode = '../third_party/unicode/18.0.0';

String _hex(int codePoint) => '0x${codePoint.toRadixString(16).toUpperCase()}';

void main() {
  final combiningClass = <int, int>{};
  final decomposition = <int, List<int>>{};
  for (final line in File('$_unicode/UnicodeData.txt').readAsLinesSync()) {
    final fields = line.split(';');
    final codePoint = int.parse(fields[0], radix: 16);
    final cc = int.parse(fields[3]);
    if (cc != 0) combiningClass[codePoint] = cc;
    // A decomposition starting with a <tag> is a compatibility one, which
    // NFC leaves alone.
    if (fields[5].isNotEmpty && !fields[5].startsWith('<')) {
      decomposition[codePoint] = [
        for (final hex in fields[5].split(' ')) int.parse(hex, radix: 16),
      ];
    }
  }

  final excluded = <int>{};
  for (final line in File(
    '$_unicode/DerivedNormalizationProps.txt',
  ).readAsLinesSync()) {
    final data = line.split('#').first.trim();
    if (data.isEmpty) continue;
    final fields = data.split(';').map((f) => f.trim()).toList();
    // wire-ok: a property name in a UCD file
    if (fields[1] != 'Full_Composition_Exclusion') continue;
    final bounds = fields[0].split('..');
    final first = int.parse(bounds.first, radix: 16);
    final last = int.parse(bounds.last, radix: 16);
    for (var c = first; c <= last; c++) {
      excluded.add(c);
    }
  }

  List<int> full(int codePoint) => switch (decomposition[codePoint]) {
    null => [codePoint],
    final parts => [for (final part in parts) ...full(part)],
  };

  // Every canonical pair that isn't excluded composes back to its source.
  final composition = <int, Map<int, int>>{};
  for (final MapEntry(key: composite, value: parts) in decomposition.entries) {
    if (parts.length != 2 || excluded.contains(composite)) continue;
    (composition[parts[0]] ??= {})[parts[1]] = composite;
  }

  print('// Generated from `tools` with');
  print(
    '// `dart run generate_normalization_tables.dart > '
    '../lib/src/normalization_tables.dart`',
  );
  print('');
  print("/// Canonical_Combining_Class, for code points where it isn't 0.");
  print('const Map<int, int> canonicalCombiningClass = {');
  for (final MapEntry(:key, :value) in combiningClass.entries) {
    print('  ${_hex(key)}: $value,');
  }
  print('};');
  print('');
  print('/// Each canonical decomposition, already fully decomposed.');
  print('const Map<int, List<int>> canonicalDecomposition = {');
  for (final codePoint in decomposition.keys) {
    print('  ${_hex(codePoint)}: [${full(codePoint).map(_hex).join(', ')}],');
  }
  print('};');
  print('');
  print(
    '/// The code point a starter and the next code point compose to, '
    'keyed by the starter, then the next.',
  );
  print('const Map<int, Map<int, int>> canonicalComposition = {');
  for (final MapEntry(key: starter, value: pairs) in composition.entries) {
    final entries = [
      for (final MapEntry(key: next, value: composite) in pairs.entries)
        '${_hex(next)}: ${_hex(composite)}',
    ];
    print('  ${_hex(starter)}: {${entries.join(', ')}},');
  }
  print('};');
}
