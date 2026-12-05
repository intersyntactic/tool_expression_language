import 'package:is_tool_expression_vocabulary/is_tool_expression_vocabulary.dart';
import 'package:test/test.dart';
import 'package:tool_expression_language/tool_expression_language.dart';

void main() {
  group('stage 1: evaluate', () {
    test('a .DOCX name ends with .docx once lowered', () {
      final expression = EndsWith(
        text: Lower(text: Literal(Text('REPORT.DOCX'))),
        suffix: Literal(Text('.docx')),
      );

      expect(
        evaluate(expression),
        isA<Boolean>().having((f) => f.value, 'value', true),
      );
    });

    test('a name ends with something other than suffix gives false.', () {
      final expression = EndsWith(
        text: Lower(text: Literal(Text('report.txt'))),
        suffix: Literal(Text('.docx')),
      );

      expect(
        evaluate(expression),
        isA<Boolean>().having((f) => f.value, 'value', false),
      );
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
        isA<Boolean>().having((f) => f.value, 'value', true),
      );
    });

    test('a reference read from JSON stands for its argument', () {
      final expression = parse(
        '{"lower": {"text": {"parameterReference": {"parameter": "fileName"}}}}',
      );

      expect(
        evaluate(expression, arguments: {fileName: Text('A.TXT')}),
        isA<Text>().having((t) => t.text, 'text', 'a.txt'),
      );
    });

    test('a reference with no argument is refused', () {
      expect(
        () => evaluate(ParameterReference(parameter: fileName)),
        throwsArgumentError,
      );
    });
  });

  group('stage 1: parse, then evaluate', () {
    test('reads the same expression from decoded JSON', () {
      final expression = parseDecoded({
        'endsWith': {
          'text': {
            'lower': {'text': 'REPORT.DOCX'},
          },
          'suffix': '.docx',
        },
      });

      expect(
        evaluate(expression),
        isA<Boolean>().having((f) => f.value, 'value', true),
      );
    });

    test('reads named operands in either order', () {
      final expression = parse(
        '{"endsWith": {"suffix": ".docx", "text": {"lower": {"text": "REPORT.DOCX"}}}}',
      );

      expect(
        evaluate(expression),
        isA<Boolean>().having((f) => f.value, 'value', true),
      );
    });

    test('reads JSON text', () {
      final expression = parse(
        '{"endsWith": {"text": {"lower": {"text": "REPORT.DOCX"}}, "suffix": ".docx"}}',
      );

      expect(
        evaluate(expression),
        isA<Boolean>().having((f) => f.value, 'value', true),
      );
    });

    test('a bare string is text, and true is a boolean', () {
      expect(
        evaluate(parse('"hi"')),
        isA<Text>().having((t) => t.text, 'text', 'hi'),
      );
      expect(
        evaluate(parse('true')),
        isA<Boolean>().having((f) => f.value, 'value', true),
      );
    });
  });
}
