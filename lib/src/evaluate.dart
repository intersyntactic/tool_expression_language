import 'package:is_tool_expression_vocabulary/is_tool_expression_vocabulary.dart';

import 'to_lower_map.dart';

Value evaluate(Expression expression) {
  return switch (expression) {
    Literal(:final value) => value,
    Lower(:final expression) => switch (evaluate(expression)) {
      Boolean() => throw Exception('Lower can only be used on Text'),
      Text(:final text) => Text(_toLower(text)),
    },
    EndsWith(:final text, :final suffix) => _endsWith(
      evaluate(text),
      evaluate(suffix),
    ),
  };
}

Boolean _endsWith(Value text, Value suffix) {
  if (text is! Text || suffix is! Text) {
    throw FormatException('EndsWith can only operate on Text');
  }
  return Boolean(text.text.endsWith(suffix.text));
}

String _toLower(String input) {
  StringBuffer buffer = StringBuffer();
  for (final code in input.runes) {
    buffer.writeCharCode(toLowerMap[code] ?? code);
  }
  return buffer.toString();
}
