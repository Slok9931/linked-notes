import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/export/front_matter.dart';

void main() {
  group('front matter', () {
    test('write then parse round-trips tricky values', () {
      final text = writeFrontMatter(<String, Object>{
        'title': 'A: "quoted" title\nwith newline',
        'pinned': true,
        'tags': <String>['a', 'b/c', 'with, comma'],
      }, 'Body text\n\nmore');
      final doc = parseFrontMatter(text);
      expect(doc.data['title'], 'A: "quoted" title\nwith newline');
      expect(doc.data['pinned'], true);
      expect(doc.data['tags'], ['a', 'b/c', 'with, comma']);
      expect(doc.body, 'Body text\n\nmore');
    });

    test('text without a header is returned as the body', () {
      final doc = parseFrontMatter('# Just a note');
      expect(doc.data, isEmpty);
      expect(doc.body, '# Just a note');
    });

    test('unterminated header is treated as body', () {
      final doc = parseFrontMatter('---\ntitle: x\nno end');
      expect(doc.data, isEmpty);
    });

    test('accepts hand-written yaml variants', () {
      final doc = parseFrontMatter(
        '---\ntitle: Plain Title\nalias: \'it\'\'s\'\ntags:\n  - one\n  - two\n'
        'draft: false\n---\nBody',
      );
      expect(doc.data['title'], 'Plain Title');
      expect(doc.data['alias'], "it's");
      expect(doc.data['tags'], ['one', 'two']);
      expect(doc.data['draft'], false);
      expect(doc.body, 'Body');
    });

    test('CRLF files are supported', () {
      final doc = parseFrontMatter('---\r\ntitle: T\r\n---\r\n\r\nx');
      expect(doc.data['title'], 'T');
      expect(doc.body, '\nx');
    });
  });
}
