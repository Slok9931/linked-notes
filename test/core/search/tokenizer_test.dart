import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/search/tokenizer.dart';

void main() {
  group('tokenize', () {
    test('lower-cases and splits on punctuation', () {
      expect(tokenize('Hello, World! foo_bar-baz'), [
        'hello',
        'world',
        'foo',
        'bar',
        'baz',
      ]);
    });

    test('keeps digits and unicode letters', () {
      expect(tokenize('Café 42 日本'), ['café', '42', '日本']);
    });

    test('offsets point at the original text', () {
      const text = 'a  Beta';
      final t = tokenizeWithOffsets(text);
      expect(t[1].term, 'beta');
      expect(text.substring(t[1].start, t[1].end), 'Beta');
    });

    test('empty input yields nothing', () {
      expect(tokenize('  --  '), isEmpty);
    });
  });
}
