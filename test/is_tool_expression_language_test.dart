import 'package:is_tool_expression_vocabulary/is_tool_expression_vocabulary.dart';
import 'package:test/test.dart';
import 'package:checked_json/checked_json.dart';
import 'package:is_tool_expression_language/is_tool_expression_language.dart';

void main() {
  group('stage 1: evaluate', () {
    test('a .DOCX name ends with .docx once lowered', () {
      final expression = EndsWith(
        text: Lower(text: Literal(Text('REPORT.DOCX'))),
        suffix: Literal(Text('.docx')),
      );

      expect(evaluate(expression), Evaluated(Boolean(true)));
    });

    test('a name ends with something other than suffix gives false.', () {
      final expression = EndsWith(
        text: Lower(text: Literal(Text('report.txt'))),
        suffix: Literal(Text('.docx')),
      );

      expect(evaluate(expression), Evaluated(Boolean(false)));
    });
  });

  group('parameter references', () {
    final fileName = ParameterName.of('fileName');

    test('a reference stands for its argument', () {
      final expression = EndsWith(
        text: Lower(text: ParameterReference(parameter: fileName)),
        suffix: Literal(Text('.docx')),
      );

      expect(
        evaluate(expression, arguments: {fileName: Text('REPORT.DOCX')}),
        Evaluated(Boolean(true)),
      );
    });

    test('a reference read from JSON stands for its argument', () {
      final expression = parse(
        '{"lower": {"text": {"parameterReference": {"parameter": "fileName"}}}}',
      );

      expect(
        evaluate(expression, arguments: {fileName: Text('A.TXT')}),
        Evaluated(Text('a.txt')),
      );
    });

    test('a reference with no argument is refused', () {
      expect(
        evaluate(ParameterReference(parameter: fileName)),
        Refused('parameterReference has no argument for "fileName"'),
      );
    });
  });

  group('records', () {
    test('a record works out each entry under its key', () {
      final expression = parse(
        '{"recordOf": {"entries": {"name": {"lower": {"text": "REPORT"}}, '
        '"tags": {"listOf": {"items": ["a"]}}, "draft": true}}}',
      );

      expect(
        evaluate(expression),
        Evaluated(
          RecordValue({
            RecordKey.of('name'): Text('report'),
            RecordKey.of('tags'): ListValue([Text('a')]),
            RecordKey.of('draft'): Boolean(true),
          }),
        ),
      );
    });

    test('an empty record works out to an empty record', () {
      expect(evaluate(RecordOf(entries: {})), Evaluated(RecordValue({})));
    });

    test('a record that grows past the node limit as it is worked out is '
        'refused', () {
      final x = ParameterName.of('x');
      final hundredNumbers = ListValue([
        for (var i = 0; i < 100; i++) WholeNumber.of(i),
      ]);
      final hundredReferences = RecordOf(
        entries: {
          for (var i = 0; i < 100; i++)
            RecordKey.of('k$i'): ParameterReference(parameter: x),
        },
      );

      expect(
        evaluate(hundredReferences, arguments: {x: hundredNumbers}),
        Refused('recordOf gave a record past the size limits'),
      );
    });

    test('lower refuses a record', () {
      expect(
        evaluate(Lower(text: RecordOf(entries: {}))),
        Refused('lower can only be used on text'),
      );
    });

    test('endsWith refuses a record', () {
      expect(
        evaluate(
          EndsWith(
            text: RecordOf(entries: {}),
            suffix: Literal(Text('.docx')),
          ),
        ),
        Refused('endsWith can only be used on text'),
      );
    });
  });

  group('endsWith compares whole characters', () {
    bool endsWith(String text, String suffix) => switch (evaluate(
      EndsWith(text: Literal(Text(text)), suffix: Literal(Text(suffix))),
    )) {
      Evaluated(value: Boolean(:final value)) => value,
      final other => throw StateError('endsWith gave $other'),
    };

    test('half of a surrogate pair is not a suffix', () {
      expect(endsWith('😀', '😀'.substring(1)), false);
    });

    test('a skin tone alone is not a suffix of a toned emoji', () {
      expect(endsWith('👍🏽', '🏽'), false);
      expect(endsWith('ok 👍🏽', '👍🏽'), true);
    });

    test('a letter is not a suffix of itself with an accent on it', () {
      expect(endsWith('café', 'e'), false);
    });

    test('é matches whether it was typed as one code point or two', () {
      expect(endsWith('café', 'é'), true);
      expect(endsWith('café', 'é'), true);
    });

    test('a flag is not split into its two letters', () {
      expect(endsWith('🇦🇺', '🇺'), false);
    });

    test('an empty suffix ends every text', () {
      expect(endsWith('', ''), true);
      expect(endsWith('a', ''), true);
    });

    test('a suffix longer than the text does not end it', () {
      expect(endsWith('a', 'ba'), false);
    });

    test('endsWith leaves the texts it compares unchanged', () {
      expect(
        evaluate(Lower(text: Literal(Text('CAFÉ')))),
        Evaluated(Text('café')),
      );
    });
  });

  group('whole numbers', () {
    test('a whole number read from JSON works out to itself', () {
      expect(evaluate(parse('3')), Evaluated(WholeNumber.of(3)));
    });

    test('an integer argument fills a parameter reference unchanged', () {
      final count = ParameterName.of('count');

      expect(
        evaluate(
          ParameterReference(parameter: count),
          arguments: {count: WholeNumber.of(42)},
        ),
        Evaluated(WholeNumber.of(42)),
      );
    });

    test('lower refuses a whole number', () {
      expect(
        evaluate(Lower(text: Literal(WholeNumber.of(3)))),
        Refused('lower can only be used on text'),
      );
    });

    test('endsWith refuses a whole number', () {
      expect(
        evaluate(
          EndsWith(
            text: Literal(WholeNumber.of(13)),
            suffix: Literal(Text('3')),
          ),
        ),
        Refused('endsWith can only be used on text'),
      );
    });
  });

  group('lists', () {
    test('a list works out to its items\' answers, in order', () {
      final expression = parse(
        '{"listOf": {"items": [{"lower": {"text": "A"}}, "B", true]}}',
      );

      expect(
        evaluate(expression),
        Evaluated(ListValue([Text('a'), Text('B'), Boolean(true)])),
      );
    });

    test('an empty list works out to an empty list', () {
      expect(evaluate(ListOf(items: [])), Evaluated(ListValue([])));
    });

    test('a list that grows past the node limit as it is worked out is '
        'refused', () {
      final x = ParameterName.of('x');
      final hundredNumbers = ListValue([
        for (var i = 0; i < 100; i++) WholeNumber.of(i),
      ]);
      final hundredReferences = ListOf(
        items: [for (var i = 0; i < 100; i++) ParameterReference(parameter: x)],
      );

      expect(
        evaluate(hundredReferences, arguments: {x: hundredNumbers}),
        Refused('listOf gave a list past the size limits'),
      );
    });

    test('a list that reaches the node limit exactly is allowed', () {
      final x = ParameterName.of('x');
      final hundredNumbers = ListValue([
        for (var i = 0; i < 100; i++) WholeNumber.of(i),
      ]);
      final ninetyNineReferences = ListOf(
        items: [for (var i = 0; i < 99; i++) ParameterReference(parameter: x)],
      );

      expect(
        evaluate(ninetyNineReferences, arguments: {x: hundredNumbers}),
        isA<Evaluated>(),
      );
    });

    test('a refusal deep inside a list refuses the whole list', () {
      final expression = ListOf(
        items: [
          Literal(Text('fine')),
          RecordOf(
            entries: {
              RecordKey.of('name'): Lower(text: Literal(Boolean(true))),
            },
          ),
        ],
      );

      expect(evaluate(expression), Refused('lower can only be used on text'));
    });

    test('lower refuses a list', () {
      expect(
        evaluate(Lower(text: ListOf(items: [Literal(Text('A'))]))),
        Refused('lower can only be used on text'),
      );
    });

    test('endsWith refuses a list', () {
      expect(
        evaluate(
          EndsWith(
            text: ListOf(items: [Literal(Text('a.docx'))]),
            suffix: Literal(Text('.docx')),
          ),
        ),
        Refused('endsWith can only be used on text'),
      );
    });
  });

  group('stage 1: lower keeps text well formed', () {
    test('lowers a letter outside the BMP without splitting its pair', () {
      // U+10400 DESERET CAPITAL LETTER LONG I lowers to U+10428.
      expect(
        evaluate(Lower(text: Literal(Text('\u{10400}')))),
        Evaluated(Text('\u{10428}')),
      );
    });
  });

  test('if is refused until its case is written', () {
    expect(
      evaluate(
        If(
          condition: Literal(Boolean(true)),
          then: Literal(Text('big')),
          otherwise: Literal(Text('small')),
        ),
      ),
      Refused('if is not supported yet'),
    );
  });

  group('stage 2: if', skip: 'if refuses until its case is written', () {
    // Refused when evaluated: lower of a boolean.
    final refusedIfEvaluated = Lower(text: Literal(Boolean(true)));

    test('gives then when the condition is true', () {
      expect(
        evaluate(
          If(
            condition: Literal(Boolean(true)),
            then: Literal(Text('big')),
            otherwise: Literal(Text('small')),
          ),
        ),
        Evaluated(Text('big')),
      );
    });

    test('gives otherwise when the condition is false', () {
      expect(
        evaluate(
          If(
            condition: Literal(Boolean(false)),
            then: Literal(Text('big')),
            otherwise: Literal(Text('small')),
          ),
        ),
        Evaluated(Text('small')),
      );
    });

    test('never evaluates otherwise when the condition is true', () {
      expect(
        evaluate(
          If(
            condition: Literal(Boolean(true)),
            then: Literal(Text('big')),
            otherwise: refusedIfEvaluated,
          ),
        ),
        Evaluated(Text('big')),
      );
    });

    test('never evaluates then when the condition is false', () {
      expect(
        evaluate(
          If(
            condition: Literal(Boolean(false)),
            then: ParameterReference(parameter: ParameterName.of('missing')),
            otherwise: Literal(Text('small')),
          ),
        ),
        Evaluated(Text('small')),
      );
    });

    test('refuses a condition that is not a boolean', () {
      expect(
        evaluate(
          If(
            condition: Literal(Text('true')),
            then: Literal(Text('big')),
            otherwise: Literal(Text('small')),
          ),
        ),
        Refused('if can only use a boolean as its condition'),
      );
    });

    test('a refused condition refuses the if', () {
      expect(
        evaluate(
          If(
            condition: refusedIfEvaluated,
            then: Literal(Text('big')),
            otherwise: Literal(Text('small')),
          ),
        ),
        Refused('lower can only be used on text'),
      );
    });
  });

  group('stage 1: parse, then evaluate', () {
    test('reads the same expression from decoded JSON', () {
      final expression = parseDecoded(
        JsonValue.parse({
          'endsWith': {
            'text': {
              'lower': {'text': 'REPORT.DOCX'},
            },
            'suffix': '.docx',
          },
        }),
      );

      expect(evaluate(expression), Evaluated(Boolean(true)));
    });

    test('reads named operands in either order', () {
      final expression = parse(
        '{"endsWith": {"suffix": ".docx", "text": {"lower": {"text": "REPORT.DOCX"}}}}',
      );

      expect(evaluate(expression), Evaluated(Boolean(true)));
    });

    test('reads JSON text', () {
      final expression = parse(
        '{"endsWith": {"text": {"lower": {"text": "REPORT.DOCX"}}, "suffix": ".docx"}}',
      );

      expect(evaluate(expression), Evaluated(Boolean(true)));
    });

    test('a bare string is text, and true is a boolean', () {
      expect(evaluate(parse('"hi"')), Evaluated(Text('hi')));
      expect(evaluate(parse('true')), Evaluated(Boolean(true)));
    });
  });
}
