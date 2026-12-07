/// A code point's Grapheme_Cluster_Break property (UAX #29).
enum GraphemeBreak {
  other,
  cr,
  lf,
  control,
  extend,
  zwj,
  regionalIndicator,
  prepend,
  spacingMark,
  l,
  v,
  t,
  lv,
  lvt,
}

/// A code point's Indic_Conjunct_Break property, which rule GB9c reads.
enum ConjunctBreak { none, consonant, extend, linker }
