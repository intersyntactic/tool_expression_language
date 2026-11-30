import 'package:checked_json/checked_json.dart';

import 'expression.dart';
import 'value.dart';

Expression parse(Object? json, [String at = '']) => switch (json) {
  String s => Literal(Text(s)),
  bool b => Literal(Boolean(b)),
  _ => switch (JsonObject.parse(json)) {
    final o? => _parseOperation(o, at),
    null => throw FormatException('TEL found invalid JSON at: $at'),
  },
};

Expression _parseOperation(JsonObject o, [String at = '']) =>
    switch (o.keys.toList()) {
      ['lower'] => Lower(parse(o['lower'], '$at/lower')),
      ['endsWith'] => _parseEndsWith(o, at: '$at/endsWith'),
      _ => throw FormatException('No valid operation found, at: $at'),
    };

EndsWith _parseEndsWith(JsonObject o, {String at = ''}) {
  final paramsObject = JsonObject.parse(o['endsWith']);

  if (paramsObject is! JsonObject || paramsObject.length != 2) {
    throw FormatException(
      "EndsWith takes a JSON object with 2 key/value pairs, at: $at",
    );
  }

  return EndsWith(
    text: parse(paramsObject['text'], '$at/text'),
    suffix: parse(paramsObject['suffix'], '$at/suffix'),
  );
}
