import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/markdown/ast.dart';
import 'package:linked_notes/core/markdown/block_parser.dart';

void main() {
  group('headings and paragraphs', () {
    test('heading levels', () {
      final b = parseMarkdown('# One\n### Three ###\n####### seven');
      expect((b[0] as HeadingBlock).level, 1);
      expect((b[1] as HeadingBlock).level, 3);
      expect(b[2], isA<ParagraphBlock>());
    });

    test('hash without space is a tag, not a heading', () {
      final b = parseMarkdown('#tag');
      expect(b.single, isA<ParagraphBlock>());
      expect((b.single as ParagraphBlock).children.single, isA<TagInline>());
    });

    test('blank lines separate paragraphs, newlines are kept inside', () {
      final b = parseMarkdown('a\nb\n\nc');
      expect(b, hasLength(2));
      final first = (b[0] as ParagraphBlock).children.single as TextInline;
      expect(first.text, 'a\nb');
    });

    test('CRLF input works', () {
      expect(parseMarkdown('# A\r\n\r\ntext'), hasLength(2));
    });
  });

  group('code blocks', () {
    test('fenced block with language', () {
      final b = parseMarkdown(
        '```dart\nvar a = 1;\n\n# not heading\n```\nafter',
      );
      final code = b[0] as CodeBlock;
      expect(code.language, 'dart');
      expect(code.code, 'var a = 1;\n\n# not heading');
      expect(b[1], isA<ParagraphBlock>());
    });

    test('unterminated fence swallows the rest', () {
      final b = parseMarkdown('```\nabc\ndef');
      expect((b.single as CodeBlock).code, 'abc\ndef');
    });

    test('fence interrupts a paragraph', () {
      expect(parseMarkdown('text\n```\ncode\n```').length, 2);
    });
  });

  group('lists', () {
    test('bullets, numbers and checkboxes', () {
      final b = parseMarkdown('- a\n- [ ] todo\n- [x] done');
      final list = b.single as ListBlock;
      expect(list.ordered, isFalse);
      expect(list.items.map((e) => e.checked), [null, false, true]);
    });

    test('ordered list numbers', () {
      final list = parseMarkdown('1. a\n2. b\n10) c').single as ListBlock;
      expect(list.ordered, isTrue);
      expect(list.items.map((e) => e.number), [1, 2, 10]);
    });

    test('blank lines between items keep one list', () {
      final b = parseMarkdown('- a\n\n- b');
      expect(b, hasLength(1));
      expect((b.single as ListBlock).items, hasLength(2));
    });

    test('indent produces depth', () {
      final list = parseMarkdown('- a\n  - b\n    - c').single as ListBlock;
      expect(list.items.map((e) => e.depth), [0, 1, 2]);
    });

    test('4-space and tab indents map to consecutive depths', () {
      final list =
          parseMarkdown('- a\n    - b\n        - c\n- d').single as ListBlock;
      expect(list.items.map((e) => e.depth), [0, 1, 2, 0]);
      final tabbed = parseMarkdown('- a\n\t- b').single as ListBlock;
      expect(tabbed.items.map((e) => e.depth), [0, 1]);
    });

    test('list item content is parsed inline', () {
      final list = parseMarkdown('- see [[A]]').single as ListBlock;
      expect(list.items.single.children.last, isA<WikiLinkInline>());
    });
  });

  group('quotes and rules', () {
    test('blockquote contains blocks', () {
      final q = parseMarkdown('> # T\n> text').single as BlockquoteBlock;
      expect(q.children[0], isA<HeadingBlock>());
      expect(q.children[1], isA<ParagraphBlock>());
    });

    test('horizontal rules', () {
      final b = parseMarkdown('---\n***\n- - -');
      expect(b.every((e) => e is RuleBlock), isTrue);
      expect(b, hasLength(3));
    });
  });
}
