import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/text/normalize.dart';

void main() {
  group('normalizeTitle', () {
    test('lower-cases and trims', () {
      expect(normalizeTitle('  Hello World '), 'hello world');
    });

    test('collapses internal whitespace including newlines and tabs', () {
      expect(normalizeTitle('a \t\n  b'), 'a b');
    });

    test('empty stays empty', () {
      expect(normalizeTitle('   '), '');
    });
  });
}
