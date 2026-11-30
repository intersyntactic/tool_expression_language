/// Reads an expression as one line of JSON, works it out, and prints its
/// value.
///
///     dart run bin/repl.dart
///     tel> {"endsWith": {"text": {"lower": "REPORT.DOCX"}, "suffix": ".docx"}}
///     true
///
/// `:q` (or end of input) quits. Restart it to pick up changes to lib/.
library;

import 'dart:io';

import 'package:checked_json/checked_json.dart'
    show decodeJsonRefusingDuplicateKeysAndUnsafeIntegers;
import 'package:tool_expression_language/tool_expression_language.dart';

void main() {
  while (true) {
    stdout.write('tel> ');
    final line = stdin.readLineSync()?.trim();
    // wire-ok: the one command typed at the prompt, read once here
    if (line == null || line == ':q') return;
    if (line.isEmpty) continue;
    stdout.writeln(_run(line));
  }
}

/// [line] read, parsed, worked out and shown, or why it couldn't be.
String _run(String line) {
  final Object? json;
  try {
    json = decodeJsonRefusingDuplicateKeysAndUnsafeIntegers(line);
  } on FormatException catch (e) {
    return 'not JSON: ${e.message}';
  }
  final Expression expression;
  try {
    expression = parse(json);
  } on FormatException catch (e) {
    return 'not an expression: ${e.message}';
  }
  try {
    return _show(evaluate(expression));
  } on Object catch (e) {
    // The REPL is where a bad expression gets tried, so it reports and
    // carries on rather than ending the session; the checker (stage 5)
    // will stop such expressions before they run.
    return 'failed while evaluating: $e';
  }
}

/// [value] as JSON writes it.
String _show(Value value) => switch (value) {
  Text(:final text) => '"$text"',
  Boolean(:final value) => '$value',
};
