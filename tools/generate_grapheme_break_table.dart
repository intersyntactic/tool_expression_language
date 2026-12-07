import 'dart:io';

import 'package:tool_expression_language/src/grapheme_break_property.dart';

const _unicode = '../third_party/unicode/18.0.0';
const _lastCodePoint = 0x10FFFF;

/// Each line of a UCD property file that isn't a comment, as its code point
/// range and its fields after the range.
Iterable<(int, int, List<String>)> _entries(String path) sync* {
  for (final line in File(path).readAsLinesSync()) {
    final data = line.split('#').first.trim();
    if (data.isEmpty) continue;
    final fields = data.split(';').map((f) => f.trim()).toList();
    final bounds = fields.first.split('..');
    final first = int.parse(bounds.first, radix: 16);
    final last = int.parse(bounds.last, radix: 16);
    yield (first, last, fields.sublist(1));
  }
}

// wire-ok: a value name in a UCD file, read once into the enum here
GraphemeBreak _graphemeBreak(String name) => switch (name) {
  'CR' => GraphemeBreak.cr,
  'LF' => GraphemeBreak.lf,
  'Control' => GraphemeBreak.control,
  'Extend' => GraphemeBreak.extend,
  'ZWJ' => GraphemeBreak.zwj,
  'Regional_Indicator' => GraphemeBreak.regionalIndicator,
  'Prepend' => GraphemeBreak.prepend,
  'SpacingMark' => GraphemeBreak.spacingMark,
  'L' => GraphemeBreak.l,
  'V' => GraphemeBreak.v,
  'T' => GraphemeBreak.t,
  'LV' => GraphemeBreak.lv,
  'LVT' => GraphemeBreak.lvt,
  _ => throw FormatException('unknown Grapheme_Cluster_Break $name'),
};

// wire-ok: a value name in a UCD file, read once into the enum here
ConjunctBreak _conjunctBreak(String name) => switch (name) {
  'Consonant' => ConjunctBreak.consonant,
  'Extend' => ConjunctBreak.extend,
  'Linker' => ConjunctBreak.linker,
  _ => throw FormatException('unknown Indic_Conjunct_Break $name'),
};

void main() {
  final graphemeBreaks = List.filled(_lastCodePoint + 1, GraphemeBreak.other);
  final pictographic = List.filled(_lastCodePoint + 1, false);
  final conjunctBreaks = List.filled(_lastCodePoint + 1, ConjunctBreak.none);

  for (final (first, last, fields) in _entries(
    '$_unicode/auxiliary/GraphemeBreakProperty.txt',
  )) {
    graphemeBreaks.fillRange(first, last + 1, _graphemeBreak(fields.first));
  }
  for (final (first, last, fields) in _entries(
    '$_unicode/emoji/emoji-data.txt',
  )) {
    // wire-ok: a property name in a UCD file
    if (fields.first == 'Extended_Pictographic') {
      pictographic.fillRange(first, last + 1, true);
    }
  }
  for (final (first, last, fields) in _entries(
    '$_unicode/DerivedCoreProperties.txt',
  )) {
    // wire-ok: a property name in a UCD file
    if (fields.first == 'InCB') {
      conjunctBreaks.fillRange(first, last + 1, _conjunctBreak(fields[1]));
    }
  }

  print('// Generated from `tools` with');
  print(
    '// `dart run generate_grapheme_break_table.dart > '
    '../lib/src/grapheme_break_table.dart`',
  );
  print('');
  print("import 'grapheme_break_property.dart';");
  print('');
  print('/// Each range starts at its code point and runs to the next start.');
  print(
    'const List<(int, GraphemeBreak, bool, ConjunctBreak)> '
    'breakPropertyRanges = [',
  );
  for (var c = 0; c <= _lastCodePoint; c++) {
    final unchanged =
        c > 0 &&
        graphemeBreaks[c] == graphemeBreaks[c - 1] &&
        pictographic[c] == pictographic[c - 1] &&
        conjunctBreaks[c] == conjunctBreaks[c - 1];
    if (unchanged) continue;
    print(
      '  (0x${c.toRadixString(16).toUpperCase()}, '
      'GraphemeBreak.${graphemeBreaks[c].name}, ${pictographic[c]}, '
      'ConjunctBreak.${conjunctBreaks[c].name}),',
    );
  }
  print('];');
}
