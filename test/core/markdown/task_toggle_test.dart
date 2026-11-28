import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/markdown/ast.dart';
import 'package:linked_notes/core/markdown/block_parser.dart';
import 'package:linked_notes/core/markdown/task_toggle.dart';

void main() {
  group('toggleTask', () {
    test('checks and unchecks the nth checkbox', () {
      const src = '- [ ] a\n- [x] b\ntext\n1. [ ] c';
      expect(toggleTask(src, 0), '- [x] a\n- [x] b\ntext\n1. [ ] c');
      expect(toggleTask(src, 1), '- [ ] a\n- [ ] b\ntext\n1. [ ] c');
      expect(toggleTask(src, 2), '- [ ] a\n- [x] b\ntext\n1. [x] c');
    });

    test('ignores fenced code and blockquotes', () {
      const src = '```\n- [ ] no\n```\n> - [ ] quoted\n- [ ] yes';
      expect(
        toggleTask(src, 0),
        '```\n- [ ] no\n```\n> - [ ] quoted\n- [x] yes',
      );
    });

    test('out of range index leaves text untouched', () {
      expect(toggleTask('- [ ] a', 5), '- [ ] a');
    });

    test('keeps CRLF line endings', () {
      expect(toggleTask('- [ ] a\r\n- [ ] b', 1), '- [ ] a\r\n- [x] b');
    });

    test('agrees with the block parser about which items are tasks', () {
      const src = '- [ ] a\n- b\n  - [x] c\n- [ ]\n- [y] d\n- [ ] e';
      final list = parseMarkdown(src).whereType<ListBlock>().single;
      final parserTasks = list.items.where((i) => i.checked != null).length;
      var togglerTasks = 0;
      while (toggleTask(src, togglerTasks) != src) {
        togglerTasks++;
      }
      expect(togglerTasks, parserTasks);
      expect(parserTasks, 3);
    });
  });
}
