/// What an expression works out to.
sealed class Value {
  const Value();
}

/// True or false.
final class Flag extends Value {
  final bool value;
  const Flag(this.value);
}

/// A piece of text.
final class Text extends Value {
  final String text;
  const Text(this.text);
}
