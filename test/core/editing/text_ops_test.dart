import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/editing/text_ops.dart';

void main() {
  group('wrapSelection', () {
    test('wraps a selection', () {
      final r = wrapSelection(
        const TextSnapshot('say hello now', 4, 9),
        '**',
        '**',
      );
      expect(r.text, 'say **hello** now');
      expect(r.selectedText, 'hello');
    });

    test('unwraps when already wrapped', () {
      final r = wrapSelection(
        const TextSnapshot('say **hello** now', 6, 11),
        '**',
        '**',
      );
      expect(r.text, 'say hello now');
      expect(r.selectedText, 'hello');
    });

    test('empty selection inserts markers with cursor inside', () {
      final r = wrapSelection(TextSnapshot.collapsed('ab', 1), '*', '*');
      expect(r.text, 'a**b');
      expect(r.selectionStart, 2);
      expect(r.selectionEnd, 2);
    });

    test('insertWikiLink wraps in double brackets', () {
      final r = insertWikiLink(const TextSnapshot('see Note', 4, 8));
      expect(r.text, 'see [[Note]]');
      expect(r.selectedText, 'Note');
    });
  });

  group('toggleLinePrefix', () {
    test('adds prefix to a single line', () {
      final r = toggleLinePrefix(TextSnapshot.collapsed('one\ntwo', 5), '- ');
      expect(r.text, 'one\n- two');
      expect(r.selectionStart, 7);
    });

    test('adds to every selected line and removes when all have it', () {
      const base = TextSnapshot('a\nb\nc', 0, 5);
      final added = toggleLinePrefix(base, '> ');
      expect(added.text, '> a\n> b\n> c');
      final removed = toggleLinePrefix(added, '> ');
      expect(removed.text, 'a\nb\nc');
    });

    test('mixed lines get the prefix only where missing', () {
      final r = toggleLinePrefix(const TextSnapshot('- a\nb', 0, 5), '- ');
      expect(r.text, '- a\n- b');
    });

    test('selection ending at a line start does not touch the next line', () {
      final r = toggleLinePrefix(const TextSnapshot('a\nb', 0, 2), '# ');
      expect(r.text, '# a\nb');
    });

    test('cursor never moves before the line start when removing', () {
      final r = toggleLinePrefix(TextSnapshot.collapsed('- x', 1), '- ');
      expect(r.text, 'x');
      expect(r.selectionStart, 0);
    });
  });

  group('insertText', () {
    test('replaces the selection and moves the cursor after the insert', () {
      final r = insertText(const TextSnapshot('say hi now', 4, 6), '[[Note]]');
      expect(r.text, 'say [[Note]] now');
      expect(r.selectionStart, 12);
      expect(r.hasSelection, isFalse);
    });

    test('inserts at a collapsed cursor', () {
      final r = insertText(TextSnapshot.collapsed('ab', 1), '#');
      expect(r.text, 'a#b');
    });
  });
}
