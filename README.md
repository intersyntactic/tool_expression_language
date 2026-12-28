# is_tool_expression_language

TEL, the tool expression language from
[agent_loop's tools-as-data design](https://github.com/intersyntactic/agent_loop/pull/35),
built by hand, one stage at a time. Each stage ends with its tests passing.

What an expression is, and how one is read from JSON (`Value`,
`Expression`, `parse`, `parseDecoded`), lives in
[is_tool_expression_vocabulary](https://github.com/intersyntactic/tool_expression_vocabulary),
shared with packages that write expressions without running them. This
package works them out: `evaluate`. Code that uses TEL imports both. A new
form is added there first; `evaluate`'s switch then stops compiling here
until it handles it. `parameterReference`, `listOf` and `recordOf` arrived
that way, ahead of the stages below.

`evaluate` returns an `Evaluation`, which is one of two things:

- `Evaluated(value)`: the expression's answer.
- `Refused(reason)`: TEL wouldn't work it out, such as `lower` on a value
  that isn't text, a parameter with no argument, or a list past the size
  limits. Each reason starts with the operation's name as the JSON writes
  it (`lower can only be used on text`).

A refusal is returned, never thrown, and the same expression and
arguments always give the same reason, so a caller that saves a refusal
and works the expression out again gets the same one back. A thrown error
means a bug in TEL.

1. Values and three expressions: `Literal`, `Lower`, `EndsWith`; `evaluate`,
   and `parse` from JSON, which grows by one case with each new expression.
   - Decided: the Unicode behind `lower` and `endsWith` comes from
     [is_unicode_text](https://pub.dev/packages/is_unicode_text), whose
     tables are generated from Unicode 18.0.0 and checked against Unicode's
     own `GraphemeBreakTest.txt` and `NormalizationTest.txt`.
   - Decided: `lower` uses that simple lowercase table, never Dart's
     `toLowerCase`, whose answers differ between the VM and the web.
   - For now: one character lowers to one character. `SpecialCasing.txt`
     is left out, so `İ` lowers to `i` rather than `i` plus a dot, and a
     final `Σ` lowers to `σ` rather than `ς`.
   - Decided: text is compared as grapheme clusters, the characters a
     person sees, split by UAX #29's rules as Unicode 18.0.0 sets them.
     `endsWith` is true when the text's last clusters are the suffix's,
     one for one, so `"👍🏽"` doesn't end with `"🏽"` and `"🇦🇺"` doesn't
     end with `"🇺"`. It doesn't use the `characters` package, which is on
     an older Unicode with a different GB9c.
   - Decided: `endsWith` compares both texts in Normalization Form C, so
     `é` matches whether it was typed as one code point or as `e` plus an
     accent. It only compares that way: a text passes through TEL with the
     code points it came with, since a tool may need a name exactly as
     written (macOS, for one, can hand back file names decomposed).
2. `if`: a form, which evaluates only the branch it picks.
   - For now: `evaluate` refuses every `if` with `if is not supported yet`.
3. `input`, `let` and `var`: names that can't shadow each other.
4. A readable syntax: a tokenizer and a parser (a Pratt parser, for
   operators like `>` in the middle) that read
   `let label = if size > 100 { "big" } else { "small" }; label`
   into the same tree as the JSON, and a printer that writes a tree back
   out that way. JSON stays the one form that's stored and hashed; this
   one is for people.
   - Decided: a record is written `record { name: …, count: … }`, so a `{`
     after `if` or `else` is always a branch, never a record.
   - Open: `input` and `bound` as reserved words, so `bound.drive` can't be
     shadowed by a `let bound`, the way the JSON's separate forms can't be.
   - Open: making `propose` stand out from ordinary calls, since it's the one
     thing that reaches the airlock.
5. The checker: `["lower", true]` is refused before anything runs.
6. `propose` and `next(input, outcomes)`: a program that can only ask.
   - Then: fresh models write the same new tools in both JSON shapes
     (positional lists and one-key objects), each answer is run through
     TEL and checked on its result and its order of actions, and the
     tasks, harness and answers are committed here.

An expression takes its operands as named parameters, even when there is
only one: `Lower(text: …)`, `EndsWith(text: …, suffix: …)`, so a call can't
swap them unnoticed. `Literal(…)` is the exception, since in JSON it is the
bare value itself.

The JSON follows the same rule. An operation is an object with exactly one
key, its name, whose value is an object of named operands. The key is the
Dart class name and each operand's key is its field name, both starting
lower-case:

```json
{"lower": {"text": "REPORT.DOCX"}}
{"endsWith": {"text": {"lower": {"text": "REPORT.DOCX"}}, "suffix": ".docx"}}
{"parameterReference": {"parameter": "fileName"}}
{"listOf": {"items": [{"lower": {"text": "A"}}, "B", true]}}
{"recordOf": {"entries": {"name": "report", "draft": true}}}
```

- In TEL, "JSON" means text, never the maps and lists decoded from it.
  `parse` reads JSON, decoding it with checked_json, which refuses a key
  named twice in one object; `jsonDecode` would keep the last and drop the
  other without a word. `parseDecoded` reads values already decoded, such
  as an expression inside a larger document checked_json read.
- Parsing refuses an object with any other keys, outside or in: Dart's map
  patterns match when the keys they name are present and ignore the rest,
  so a misspelt `"sufix"` beside `"suffix"` needs an explicit check.
- A hash is never taken of the JSON as received. The expression is parsed,
  then written out again by TEL with its keys sorted, and that is hashed, so
  key order, spacing and `\u` escapes can't change a hash.
- Every JSON object is an operation; no object is a literal value. A record
  is written with `recordOf`, whose `entries` are its fields:
  `{"recordOf": {"entries": {"title": …, "count": …}}}`.
- A JSON array only ever means "this operand is a sequence", as in
  `{"listOf": {"items": [a, b]}}`. A bare array is refused.
- agent_loop's design (https://github.com/intersyntactic/agent_loop/pull/35)
  wrote positional lists (`["endsWith", text, suffix]`). That pull request
  is closed, and TEL uses the shape above.

```
dart test
dart analyze --fatal-infos
```

## Trying expressions

`bin/repl.dart` reads an expression as one line of JSON, works it out and
prints its value. A bare string is text, `true` and `false` are booleans,
and an object's one key is its operation's name. A line that isn't an
expression is reported with where in the tree it went wrong, as a JSON
Pointer; an expression TEL refuses to work out prints `refused:` and the
reason.

```
dart run bin/repl.dart
tel> {"endsWith": {"text": {"lower": {"text": "REPORT.DOCX"}}, "suffix": ".docx"}}
true
tel> {"endsWith": {"suffix": ".docx", "text": "report.pdf"}}
false
tel> {"endsWith": {"text": {"lower": {"text": {"shout": "a"}}}, "suffix": ".docx"}}
not an expression: No valid operation found, at: /endsWith/text/lower/text
tel> {"lower": {"text": "a"}, "lower": {"text": "b"}}
not an expression: duplicate key "lower"
tel> {"lower": {"text": true}}
refused: lower can only be used on text
tel> :q
```

Restart it after changing `lib/`. After a refusal the session carries on; a
bug inside `evaluate` ends it, with the stack trace.
