import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/export/file_names.dart';

void main() {
  group('safeFileName', () {
    test('strips illegal characters and collapses spaces', () {
      expect(safeFileName('a/b:c*d?  e'), 'a b c d e');
    });

    test('empty and dot-only titles become Untitled', () {
      expect(safeFileName('   '), 'Untitled');
      expect(safeFileName('...'), 'Untitled');
    });

    test('reserved device names are prefixed', () {
      expect(safeFileName('CON'), '_CON');
    });

    test('long names are truncated', () {
      expect(safeFileName('x' * 300).length, 100);
    });
  });

  group('uniqueMarkdownFileName', () {
    test('adds numeric suffixes case-insensitively', () {
      final used = <String>{};
      expect(uniqueMarkdownFileName('Note', used), 'Note.md');
      expect(uniqueMarkdownFileName('note', used), 'note (2).md');
      expect(uniqueMarkdownFileName('NOTE', used), 'NOTE (3).md');
    });
  });
}
