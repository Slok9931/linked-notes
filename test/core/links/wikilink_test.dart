import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/links/wikilink.dart';

void main() {
  group('extractWikiLinks', () {
    test('finds simple links with offsets', () {
      const text = 'See [[Alpha]] and [[Beta Note]].';
      final links = extractWikiLinks(text);
      expect(links.map((l) => l.target), ['Alpha', 'Beta Note']);
      expect(text.substring(links[0].start, links[0].end), '[[Alpha]]');
    });

    test('parses aliases', () {
      final l = extractWikiLinks('x [[Alpha|the first]] y').single;
      expect(l.target, 'Alpha');
      expect(l.alias, 'the first');
      expect(l.label, 'the first');
    });

    test('empty alias falls back to target', () {
      final l = extractWikiLinks('[[Alpha|]]').single;
      expect(l.alias, isNull);
      expect(l.label, 'Alpha');
    });

    test('trims whitespace inside brackets', () {
      expect(extractWikiLinks('[[  Alpha  ]]').single.target, 'Alpha');
    });

    test('ignores links in inline code and fences', () {
      const text = 'a `[[no]]` b\n```\n[[nope]]\n```\n[[yes]]';
      expect(extractWikiLinks(text).map((l) => l.target), ['yes']);
    });

    test('does not span lines or nest', () {
      expect(extractWikiLinks('[[a\nb]]'), isEmpty);
      expect(extractWikiLinks('[[]]'), isEmpty);
      expect(extractWikiLinks('[[a [[b]]').single.target, 'b');
    });
  });
}
