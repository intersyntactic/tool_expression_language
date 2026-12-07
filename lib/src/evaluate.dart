import 'package:is_tool_expression_vocabulary/is_tool_expression_vocabulary.dart';

import 'graphemes.dart';
import 'normalization.dart';
import 'to_lower_map.dart';

/// The answer to [expression], with each parameter reference standing for
/// its value in [arguments].
Value evaluate(
  Expression expression, {
  Map<ParameterName, Value> arguments = const {},
}) {
  Value inner(Expression expression) =>
      evaluate(expression, arguments: arguments);

  return switch (expression) {
    Literal(:final value) => value,
    Lower(:final text) => switch (inner(text)) {
      Boolean() ||
      WholeNumber() ||
      ListValue() ||
      RecordValue() => throw Exception('Lower can only be used on Text'),
      Text(:final text) => Text(_toLower(text)),
    },
    EndsWith(:final text, :final suffix) => _endsWith(
      inner(text),
      inner(suffix),
    ),
    ListOf(:final items) => ListValue([for (final item in items) inner(item)]),
    RecordOf(:final entries) => RecordValue({
      for (final MapEntry(:key, :value) in entries.entries) key: inner(value),
    }),
    ParameterReference(:final parameter) =>
      arguments[parameter] ??
          (throw ArgumentError(
            'no argument for parameter "${parameter.name}"',
          )),
  };
}

Boolean _endsWith(Value text, Value suffix) {
  if (text is! Text || suffix is! Text) {
    throw FormatException('EndsWith can only operate on Text');
  }
  return Boolean(endsWithGraphemes(nfc(text.text), nfc(suffix.text)));
}

String _toLower(String input) {
  StringBuffer buffer = StringBuffer();
  for (final code in input.runes) {
    buffer.writeCharCode(toLowerMap[code] ?? code);
  }
  return buffer.toString();
}
