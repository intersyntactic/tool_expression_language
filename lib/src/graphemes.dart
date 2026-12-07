import 'grapheme_break_property.dart';
import 'grapheme_break_table.dart';

/// [text] split into grapheme clusters by UAX #29's default rules, using
/// properties from Unicode 18.0.0.
List<String> graphemes(String text) {
  final clusters = <String>[];
  final segmenter = _Segmenter();
  var clusterStart = 0;
  var offset = 0;
  for (final codePoint in text.runes) {
    if (segmenter.breaksBefore(_propertiesOf(codePoint)) && offset > 0) {
      clusters.add(text.substring(clusterStart, offset));
      clusterStart = offset;
    }
    offset += codePoint > 0xFFFF ? 2 : 1;
  }
  if (offset > clusterStart) clusters.add(text.substring(clusterStart));
  return clusters;
}

/// Whether [text]'s last grapheme clusters are [suffix]'s, one for one.
bool endsWithGraphemes(String text, String suffix) {
  final textClusters = graphemes(text);
  final suffixClusters = graphemes(suffix);
  final start = textClusters.length - suffixClusters.length;
  if (start < 0) return false;
  for (var i = 0; i < suffixClusters.length; i++) {
    if (textClusters[start + i] != suffixClusters[i]) return false;
  }
  return true;
}

typedef _Properties = (GraphemeBreak, bool, ConjunctBreak);

/// The properties of [codePoint]: the last range in the table whose start
/// is at or below it.
_Properties _propertiesOf(int codePoint) {
  var low = 0;
  var high = breakPropertyRanges.length - 1;
  while (low < high) {
    final middle = (low + high + 1) >> 1;
    if (breakPropertyRanges[middle].$1 <= codePoint) {
      low = middle;
    } else {
      high = middle - 1;
    }
  }
  final (_, graphemeBreak, pictographic, conjunctBreak) =
      breakPropertyRanges[low];
  return (graphemeBreak, pictographic, conjunctBreak);
}

/// Walks code points one at a time, remembering what the rules that look
/// further back than one code point need.
class _Segmenter {
  GraphemeBreak? _previous;

  /// Regional indicators in a row, ending at the previous code point (GB12,
  /// GB13).
  var _regionalIndicators = 0;

  /// The previous code points are Extended_Pictographic Extend* (GB11).
  var _pictographicThenExtends = false;

  /// The previous code point is a ZWJ that follows that sequence (GB11).
  var _zwjAfterPictographic = false;

  /// The previous code points are an InCB Linker then InCB Extend* (GB9c,
  /// `\p{InCB=Linker} \p{InCB=Extend}* × \p{InCB=Consonant}` since Unicode
  /// 18.0.0, with no Consonant needed before the Linker).
  var _conjunctLinker = false;

  /// Whether a cluster ends before a code point with [next]'s properties,
  /// then moves past it.
  bool breaksBefore(_Properties next) {
    final breaks = _breaks(next);
    _advance(next);
    return breaks;
  }

  bool _breaks(_Properties next) {
    final (nextBreak, nextPictographic, nextConjunct) = next;
    final previous = _previous;
    if (previous == null) return true;
    return switch ((previous, nextBreak)) {
      (GraphemeBreak.cr, GraphemeBreak.lf) => false, // GB3
      (GraphemeBreak.control || GraphemeBreak.cr || GraphemeBreak.lf, _) =>
        true, // GB4
      (_, GraphemeBreak.control || GraphemeBreak.cr || GraphemeBreak.lf) =>
        true, // GB5
      (
        GraphemeBreak.l,
        GraphemeBreak.l ||
            GraphemeBreak.v ||
            GraphemeBreak.lv ||
            GraphemeBreak.lvt,
      ) =>
        false, // GB6
      (
        GraphemeBreak.lv || GraphemeBreak.v,
        GraphemeBreak.v || GraphemeBreak.t,
      ) =>
        false, // GB7
      (GraphemeBreak.lvt || GraphemeBreak.t, GraphemeBreak.t) => false, // GB8
      (_, GraphemeBreak.extend || GraphemeBreak.zwj) => false, // GB9
      (_, GraphemeBreak.spacingMark) => false, // GB9a
      (GraphemeBreak.prepend, _) => false, // GB9b
      _ when _conjunctLinker && nextConjunct == ConjunctBreak.consonant =>
        false, // GB9c
      _ when _zwjAfterPictographic && nextPictographic => false, // GB11
      (GraphemeBreak.regionalIndicator, GraphemeBreak.regionalIndicator) =>
        _regionalIndicators.isEven, // GB12, GB13
      _ => true, // GB999
    };
  }

  void _advance(_Properties next) {
    final (nextBreak, nextPictographic, nextConjunct) = next;
    _regionalIndicators = nextBreak == GraphemeBreak.regionalIndicator
        ? _regionalIndicators + 1
        : 0;
    _zwjAfterPictographic =
        nextBreak == GraphemeBreak.zwj && _pictographicThenExtends;
    _pictographicThenExtends =
        nextPictographic ||
        (nextBreak == GraphemeBreak.extend && _pictographicThenExtends);
    _conjunctLinker = switch (nextConjunct) {
      ConjunctBreak.linker => true,
      ConjunctBreak.extend => _conjunctLinker,
      ConjunctBreak.consonant || ConjunctBreak.none => false,
    };
    _previous = nextBreak;
  }
}
