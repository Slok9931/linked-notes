import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/markdown/ast.dart';
import 'package:linked_notes/core/markdown/inline_parser.dart';

/// Renders the AST to a compact string so assertions stay readable.
String dump(List<Inline> nodes) => nodes.map(_one).join();

String _one(Inline n) => switch (n) {
  TextInline(:final text) => text,
  BoldInline(:final children) => '<b>${dump(children)}</b>',
  ItalicInline(:final children) => '<i>${dump(children)}</i>',
  CodeInline(:final code) => '<c>$code</c>',
  WikiLinkInline(:final target, :final alias) =>
    '<w ${alias == null ? target : '$target|$alias'}>',
  TagInline(:final tag) => '<t $tag>',
};

void main() {
  String p(String s) => dump(parseInlines(s));

  group('plain text and code', () {
    test('plain text passes through', () {
      expect(p('hello world'), 'hello world');
    });

    test('inline code', () {
      expect(p('a `x*y` b'), 'a <c>x*y</c> b');
    });

    test('unmatched backtick is literal', () {
      expect(p('a `b'), 'a `b');
      expect(p('``a`'), '``a`');
    });

    test('escapes', () {
      expect(p(r'\*not\*'), '*not*');
    });
  });

  group('emphasis', () {
    test('bold and italic', () {
      expect(
        p('**b** and *i* and __b__ and _i_'),
        '<b>b</b> and <i>i</i> and <b>b</b> and <i>i</i>',
      );
    });

    test('nesting', () {
      expect(p('**a *b* c**'), '<b>a <i>b</i> c</b>');
      expect(p('*a **b** c*'), '<i>a <b>b</b> c</i>');
      expect(p('***both***'), '<b><i>both</i></b>');
    });

    test('spaces around delimiters prevent emphasis', () {
      expect(p('2 * 3 * 4'), '2 * 3 * 4');
      expect(p('** x**'), '** x**');
    });

    test('intraword underscores are not emphasis', () {
      expect(p('snake_case_name'), 'snake_case_name');
    });

    test('unclosed delimiters are literal', () {
      expect(p('**oops'), '**oops');
      expect(p('*oops'), '*oops');
    });

    test('code inside emphasis is preserved', () {
      expect(p('**use `x`**'), '<b>use <c>x</c></b>');
    });
  });

  group('wikilinks and tags', () {
    test('wikilinks with alias', () {
      expect(p('see [[A]] and [[B|bee]]'), 'see <w A> and <w B|bee>');
    });

    test('tags', () {
      expect(p('x #Foo/bar, y'), 'x <t foo/bar>, y');
    });

    test('hash inside a word is not a tag', () {
      expect(p('c#sharp'), 'c#sharp');
    });

    test('unclosed wikilink is literal', () {
      expect(p('[[open'), '[[open');
    });

    test('wikilink inside bold', () {
      expect(p('**[[A]]**'), '<b><w A></b>');
    });
  });
}
