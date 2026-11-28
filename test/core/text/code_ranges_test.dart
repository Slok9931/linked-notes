import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/text/code_ranges.dart';
import 'package:linked_notes/core/text/span.dart';

void main() {
  group('findCodeRanges', () {
    test('finds an inline span', () {
      const text = 'a `b c` d';
      final r = findCodeRanges(text);
      expect(r, hasLength(1));
      expect(text.substring(r.first.start, r.first.end), '`b c`');
    });

    test('ignores unmatched backtick', () {
      expect(findCodeRanges('a ` b'), isEmpty);
    });

    test('finds a fenced block', () {
      const text = 'x\n```dart\nfoo [[bar]]\n```\ny';
      final r = findCodeRanges(text);
      expect(r, hasLength(1));
      final s = text.substring(r.first.start, r.first.end);
      expect(s.startsWith('```dart'), isTrue);
      expect(s.endsWith('```'), isTrue);
      expect(text.substring(r.first.end), '\ny');
    });

    test('unterminated fence runs to the end', () {
      const text = 'a\n```\nb\nc';
      final r = findCodeRanges(text);
      expect(r.single, const Span(2, text.length));
    });

    test('backticks inside fences do not create inline spans', () {
      const text = '```\n`x`\n```';
      expect(findCodeRanges(text), hasLength(1));
    });

    test('double-backtick spans may contain single backticks', () {
      const text = '``a`b``';
      expect(findCodeRanges(text).single, const Span(0, text.length));
    });
  });
}
