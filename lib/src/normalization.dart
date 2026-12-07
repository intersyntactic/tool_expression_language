import 'normalization_tables.dart';

// Hangul syllables decompose and compose by arithmetic, not by table
// (Unicode chapter 3.12).
const _syllableBase = 0xAC00;
const _leadingBase = 0x1100;
const _vowelBase = 0x1161;
const _trailingBase = 0x11A7;
const _vowelCount = 21;
const _trailingCount = 28;
const _leadingCount = 19;
const _syllablesPerLeading = _vowelCount * _trailingCount;
const _syllableCount = _leadingCount * _syllablesPerLeading;

/// [text] in Normalization Form C (UAX #15), using data from Unicode
/// 18.0.0: canonically equivalent strings come out as the same code points.
String nfc(String text) => String.fromCharCodes(_compose(_decompose(text)));

int _combiningClass(int codePoint) => canonicalCombiningClass[codePoint] ?? 0;

/// [text] fully decomposed, with each run of combining marks in canonical
/// order.
List<int> _decompose(String text) {
  final decomposed = <int>[];
  for (final codePoint in text.runes) {
    final syllable = codePoint - _syllableBase;
    if (syllable >= 0 && syllable < _syllableCount) {
      decomposed.add(_leadingBase + syllable ~/ _syllablesPerLeading);
      decomposed.add(
        _vowelBase + (syllable % _syllablesPerLeading) ~/ _trailingCount,
      );
      final trailing = syllable % _trailingCount;
      if (trailing != 0) decomposed.add(_trailingBase + trailing);
    } else {
      decomposed.addAll(canonicalDecomposition[codePoint] ?? [codePoint]);
    }
  }
  // Canonical ordering: a stable sort of each run of non-zero classes.
  for (var i = 1; i < decomposed.length; i++) {
    final mark = decomposed[i];
    final cc = _combiningClass(mark);
    if (cc == 0) continue;
    var j = i;
    // A mark never moves past a starter (class 0) or one of its own class.
    while (j > 0 && _combiningClass(decomposed[j - 1]) > cc) {
      decomposed[j] = decomposed[j - 1];
      j--;
    }
    decomposed[j] = mark;
  }
  return decomposed;
}

/// What [starter] and [next] compose to, or null when they don't.
int? _composePair(int starter, int next) {
  final leading = starter - _leadingBase;
  final vowel = next - _vowelBase;
  if (leading >= 0 &&
      leading < _leadingCount &&
      vowel >= 0 &&
      vowel < _vowelCount) {
    return _syllableBase + (leading * _vowelCount + vowel) * _trailingCount;
  }
  final syllable = starter - _syllableBase;
  final trailing = next - _trailingBase;
  if (syllable >= 0 &&
      syllable < _syllableCount &&
      syllable % _trailingCount == 0 &&
      trailing > 0 &&
      trailing < _trailingCount) {
    return starter + trailing;
  }
  return canonicalComposition[starter]?[next];
}

/// [decomposed] with each code point joined to the last starter before it,
/// where nothing between blocks them and the pair composes.
List<int> _compose(List<int> decomposed) {
  final composed = <int>[];
  int? starterAt;
  var lastClass = 0;
  for (final codePoint in decomposed) {
    final cc = _combiningClass(codePoint);
    final starter = starterAt;
    if (starter != null) {
      final adjacent = starter == composed.length - 1;
      if (adjacent || (lastClass != 0 && lastClass < cc)) {
        final composite = _composePair(composed[starter], codePoint);
        if (composite != null) {
          composed[starter] = composite;
          continue;
        }
      }
    }
    if (cc == 0) starterAt = composed.length;
    lastClass = cc;
    composed.add(codePoint);
  }
  return composed;
}
