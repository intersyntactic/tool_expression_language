# Changelog

## 0.1.0

- Stage 1 of TEL: `evaluate(expression, arguments: …)` works out an
  `Expression` from is_tool_expression_vocabulary ^0.2.1 to a `Value`.
  It handles `Literal`, `Lower`, `EndsWith`, `ParameterReference`, `ListOf`
  and `RecordOf`.
- `lower` lowers each code point by Unicode 18.0.0's simple lowercase.
  `endsWith` compares grapheme clusters in Normalization Form C. Both come
  from is_unicode_text.
- `evaluate` throws when it refuses, and the type it throws depends on the
  refusal. `lower` on a value that isn't `Text` throws an `Exception`, and
  `endsWith` on one throws a `FormatException`. A parameter with no argument
  throws an `ArgumentError`, and so does a list or record result past the
  vocabulary's limits. A later version will return a refusal instead of
  throwing one.
- `evaluate` is pure: the same expression and arguments always give the
  same value or the same refusal.
