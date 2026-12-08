import 'package:is_tool_expression_vocabulary/is_tool_expression_vocabulary.dart';
import 'package:is_unicode_text/is_unicode_text.dart';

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
      Text(:final text) => Text(simpleLowercase(text)),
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
  return Boolean(endsWithGraphemeClusters(text.text, suffix.text));
}

/// What [evaluate] gives: the expression's value, or why it refused to work
/// one out.
sealed class Evaluation {
  const Evaluation();
}

/// An expression that worked out to [value].
final class Evaluated extends Evaluation {
  const Evaluated(this.value);

  /// The expression's answer.
  final Value value;

  @override
  String toString() => 'Evaluated: $value';

  @override
  bool operator ==(Object other) => other is Evaluated && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

/// An expression TEL refused to work out, such as `lower` on a value that
/// isn't text.
final class Refused extends Evaluation {
  const Refused(this.reason);

  /// Why, in words for a person. The same expression and arguments always
  /// give the same reason.
  final String reason;

  @override
  String toString() => 'Refused: $reason';

  @override
  bool operator ==(Object other) => other is Refused && other.reason == reason;

  @override
  int get hashCode => reason.hashCode;
}
