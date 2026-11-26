import 'expression.dart';
import 'value.dart';

Value evaluate(Expression expression) {
  return switch (expression) {
    Literal(:final value) => value,
    Lower(:final expression) => switch (evaluate(expression)) {
      Flag() => throw Exception('Lower can only be used on Text'),
      Text(:final text) => Text(text.toLowerCase()),
    },
    EndsWith(:final text, :final suffix) => endsWith(
      evaluate(text),
      evaluate(suffix),
    ),
  };
}

Flag endsWith(Value text, Value suffix) {
  if (text is! Text || suffix is! Text) {
    throw Exception('EndsWith can only operate on Text');
  }
  return Flag(text.text.endsWith(suffix.text));
}
