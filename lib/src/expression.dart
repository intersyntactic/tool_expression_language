import 'value.dart';

/// A question whose answer is a [Value]: worked out by `evaluate`.
sealed class Expression {
  const Expression();
}

/// An expression whose answer is written inside it.
final class Literal extends Expression {
  const Literal(this.value);
  final Value value;
}

/// An expression that holds an expression, whose value will be converted
/// to lower case at run time.
final class Lower extends Expression {
  const Lower(this.expression);
  final Expression expression;
}
