import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/links/link_rewriter.dart';

void main() {
  group('rewriteWikiLinks', () {
    test('renames plain and aliased links', () {
      expect(
        rewriteWikiLinks('a [[Old]] b [[old|x]] c [[Other]]', 'Old', 'New'),
        'a [[New]] b [[New|x]] c [[Other]]',
      );
    });

    test('leaves code untouched and returns same text when no match', () {
      const text = '`[[Old]]` and [[Else]]';
      expect(rewriteWikiLinks(text, 'Old', 'New'), text);
    });
  });
}
