import 'dart:io';

import 'package:test/test.dart';
import 'package:tool_expression_language/src/graphemes.dart';
import 'package:tool_expression_language/src/normalization.dart';

const _unicode = 'third_party/unicode/18.0.0';

/// The hex code points [field] lists, separated by spaces, as a string.
String _codePoints(String field) => String.fromCharCodes([
  for (final hex in field.trim().split(' '))
    if (hex.isNotEmpty) int.parse(hex, radix: 16),
]);

void main() {
  test('graphemes splits every line of GraphemeBreakTest.txt as it says', () {
    final lines = File('$_unicode/auxiliary/GraphemeBreakTest.txt')
        .readAsLinesSync()
        .map((line) => line.split('#').first.trim())
        .where((line) => line.isNotEmpty);
    var checked = 0;
    for (final line in lines) {
      // `÷ 0020 × 0308 ÷`: each ÷ is a boundary, each × is not.
      final clusters = [
        for (final cluster in line.split('÷'))
          if (cluster.trim().isNotEmpty)
            _codePoints(cluster.replaceAll('×', ' ')),
      ];
      expect(graphemes(clusters.join()), clusters, reason: line);
      checked++;
    }
    expect(checked, 853);
  });

  test('nfc meets every line of NormalizationTest.txt', () {
    final lines = File('$_unicode/NormalizationTest.txt')
        .readAsLinesSync()
        .map((line) => line.split('#').first.trim())
        .where((line) => line.isNotEmpty && !line.startsWith('@'));
    var checked = 0;
    for (final line in lines) {
      final [c1, c2, c3, c4, c5, ...] = [
        for (final field in line.split(';')) _codePoints(field),
      ];
      // NFC(c1) = NFC(c2) = NFC(c3) = c2, and NFC(c4) = NFC(c5) = c4.
      for (final source in [c1, c2, c3]) {
        expect(nfc(source), c2, reason: line);
      }
      for (final source in [c4, c5]) {
        expect(nfc(source), c4, reason: line);
      }
      checked++;
    }
    expect(checked, greaterThan(19000));
  });
}
