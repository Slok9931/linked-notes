import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/tags/tag_parser.dart';

void main() {
  group('extractTags', () {
    test('finds simple tags, lower-cased and de-duplicated', () {
      expect(extractTags('hello #Foo and #bar #foo'), ['foo', 'bar']);
    });

    test('supports nested tags', () {
      expect(extractTags('#project/app and #a/b/c'), ['project/app', 'a/b/c']);
    });

    test('headings are not tags', () {
      expect(extractTags('# Title\n## Sub\ntext #real'), ['real']);
    });

    test('numeric-only hashes are not tags', () {
      expect(extractTags('issue #123 but #v2 is'), ['v2']);
    });

    test('ignores code and urls and wikilink anchors', () {
      const text =
          'a `#no` b\n```\n#nope\n```\nhttp://x.com/#frag [[N#h]] #yes';
      expect(extractTags(text), ['yes']);
    });

    test('trailing punctuation is not part of the tag', () {
      expect(extractTags('(#one), #two. #three/'), ['one', 'two', 'three']);
    });

    test('tags at the start of text and after newline', () {
      expect(extractTags('#a\n#b'), ['a', 'b']);
    });

    test('unicode letters are allowed', () {
      expect(extractTags('#café #日本語'), ['café', '日本語']);
    });
  });

  group('nested tag helpers', () {
    test('tagAncestors lists every prefix', () {
      expect(tagAncestors('a/b/c'), ['a', 'a/b', 'a/b/c']);
      expect(tagAncestors('solo'), ['solo']);
    });

    test('tagMatchesFilter respects segment boundaries', () {
      expect(tagMatchesFilter('project/app', 'project'), isTrue);
      expect(tagMatchesFilter('project', 'project'), isTrue);
      expect(tagMatchesFilter('projection', 'project'), isFalse);
    });

    test('normalizeTag strips hash and lower-cases', () {
      expect(normalizeTag('#Foo/'), 'foo');
    });
  });
}
