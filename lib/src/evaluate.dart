import 'package:is_tool_expression_vocabulary/is_tool_expression_vocabulary.dart';
import 'package:is_unicode_text/is_unicode_text.dart';

/// The answer to [expression], with each parameter reference standing for
/// its value in [arguments], or why TEL refused to work one out.
Evaluation evaluate(
  Expression expression, {
  Map<ParameterName, Value> arguments = const {},
}) {
  try {
    return Evaluated(_evaluate(expression, arguments));
  } on _Refusal catch (refusal) {
    return Refused(refusal.reason);
  }
}

/// Carries a refusal out of [_evaluate]'s recursion to [evaluate], which
/// returns it as [Refused]; it never leaves this file.
final class _Refusal implements Exception {
  const _Refusal(this.reason);

  final String reason;
}

Value _evaluate(Expression expression, Map<ParameterName, Value> arguments) {
  Value inner(Expression expression) => _evaluate(expression, arguments);

  return switch (expression) {
    Literal(:final value) => value,
    Lower(:final text) => switch (inner(text)) {
      Boolean() ||
      WholeNumber() ||
      ListValue() ||
      RecordValue() => throw const _Refusal('lower can only be used on text'),
      Text(:final text) => Text(simpleLowercase(text)),
    },
    EndsWith(:final text, :final suffix) => _endsWith(
      inner(text),
      inner(suffix),
    ),
    ListOf(:final items) =>
      ListValue.withItems([for (final item in items) inner(item)]) ??
          (throw const _Refusal('listOf gave a list past the size limits')),
    RecordOf(:final entries) =>
      RecordValue.withEntries({
            for (final MapEntry(:key, :value) in entries.entries)
              key: inner(value),
          }) ??
          (throw const _Refusal('recordOf gave a record past the size limits')),
    If() => throw const _Refusal('if is not supported yet'),
    ParameterReference(:final parameter) =>
      arguments[parameter] ??
          (throw _Refusal(
            'parameterReference has no argument for "${parameter.name}"',
          )),
  };
}

Boolean _endsWith(Value text, Value suffix) {
  if (text is! Text || suffix is! Text) {
    throw const _Refusal('endsWith can only be used on text');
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
