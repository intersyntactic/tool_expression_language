# Changelog

## 0.4.0

- Works out expressions from is_tool_expression_vocabulary ^0.4.0. Its
  `Text`, `ParameterName` and `RecordKey` refuse a lone surrogate or a
  noncharacter, and `Text(...)` throws an `ArgumentError` for one. `lower`
  can't make one from text that has none, so it never throws.
- From the vocabulary's 0.4.0: `ParameterName.limits` and `RecordKey.limits`
  are now `.rules`, and `TreeSize` is no longer exported.

## 0.3.0

- Works out expressions from is_tool_expression_vocabulary ^0.3.0, which
  adds `If`. TEL refuses every `if` for now with `if is not supported
  yet`; working one out comes in a later release.
- Each refusal reason starts with its operation's name as the JSON writes
  it: `lower can only be used on text`, `endsWith can only be used on
  text`, `parameterReference has no argument for "fileName"`. A caller that
  compares reason text needs the new wording.
- From the vocabulary's 0.3.0: `parseDecoded` and `Value.fromJson` take a
  checked_json `JsonValue`, names count grapheme clusters, and `toJson`
  writes keys sorted.

## 0.2.0

- `evaluate` returns an `Evaluation` and no longer throws to refuse.
  `Evaluation` is sealed and has two cases. `Evaluated(value)` holds the
  answer. `Refused(reason)` holds why TEL wouldn't work one out, in words
  for a person. A caller switches on it, and the compiler makes it handle
  both cases.
- Every refusal is a `Refused`: `lower` or `endsWith` on a value that isn't
  `Text`, a parameter with no argument, and a list or record result past the
  vocabulary's limits. A refusal anywhere inside the expression refuses the
  whole expression.
- Anything `evaluate` still throws is a bug in TEL, never a refusal.
- `Evaluated` and `Refused` compare by what they hold. The same expression
  and arguments always give an equal `Evaluation`, the reason included.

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
