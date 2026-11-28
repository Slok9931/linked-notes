import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/links/link_index.dart';
import 'package:linked_notes/core/models/note.dart';

Note note(String id, String title, String body, {int minute = 0}) => Note(
  id: id,
  title: title,
  body: body,
  createdAt: DateTime.utc(2025, 1, 1, 0, minute),
  updatedAt: DateTime.utc(2025, 1, 1, 0, minute),
);

void main() {
  group('resolution and outgoing links', () {
    final index = LinkIndex.build([
      note('a', 'Alpha', 'to [[beta]] and [[ BETA ]] and [[Ghost]] [[Alpha]]'),
      note('b', 'Beta', 'to [[Alpha|first]]'),
    ]);

    test('resolve is case and whitespace insensitive', () {
      expect(index.resolve('  bEtA ')?.id, 'b');
      expect(index.resolve('nothing'), isNull);
    });

    test('outgoing is unique and excludes self and unresolved', () {
      expect(index.outgoing('a'), ['b']);
      expect(index.outgoing('b'), ['a']);
    });

    test('duplicate titles resolve to the oldest note', () {
      final i = LinkIndex.build([
        note('new', 'Same', '', minute: 5),
        note('old', 'Same', '', minute: 1),
      ]);
      expect(i.resolve('same')?.id, 'old');
    });
  });

  group('linked mentions', () {
    test('lists each linking note with a snippet', () {
      final index = LinkIndex.build([
        note('a', 'Alpha', 'Intro\nWe rely on [[Beta]] heavily.'),
        note('b', 'Beta', 'nothing'),
        note('c', 'Gamma', '[[beta|B]] twice [[Beta]]'),
      ]);
      final m = index.linkedMentions('b');
      expect(m.map((e) => e.noteId).toSet(), {'a', 'c'});
      expect(m.where((e) => e.noteId == 'c'), hasLength(2));
      expect(
        m.firstWhere((e) => e.noteId == 'a').snippet,
        'We rely on [[Beta]] heavily.',
      );
    });

    test('self links are not backlinks', () {
      final index = LinkIndex.build([note('a', 'Alpha', '[[Alpha]]')]);
      expect(index.linkedMentions('a'), isEmpty);
    });
  });

  group('unlinked mentions', () {
    test('finds plain-text mentions, whole words only', () {
      final index = LinkIndex.build([
        note('t', 'Flutter', ''),
        note('a', 'A', 'I love flutter apps. Fluttering is not it.'),
        note('b', 'B', 'uses `Flutter` in code and [[Flutter]] link'),
        note('c', 'C', 'See [[Other|Flutter]] alias text'),
      ]);
      final m = index.unlinkedMentions('t');
      expect(m.map((e) => e.noteId), ['a']);
      expect(m.single.snippet, contains('flutter apps'));
    });

    test('notes that already link are excluded', () {
      final index = LinkIndex.build([
        note('t', 'Dart', ''),
        note('a', 'A', '[[Dart]] and Dart again'),
      ]);
      expect(index.unlinkedMentions('t'), isEmpty);
    });

    test('multi-word titles match across flexible whitespace', () {
      final index = LinkIndex.build([
        note('t', 'Graph Theory', ''),
        note('a', 'A', 'Notes on graph   theory today'),
      ]);
      expect(index.unlinkedMentions('t'), hasLength(1));
    });
  });

  group('unresolved links', () {
    final index = LinkIndex.build([
      note('a', 'A', '[[Ghost]] [[ghost]] [[Real]]'),
      note('b', 'B', '[[Ghost]] [[Other]]'),
      note('r', 'Real', ''),
    ]);

    test('counts notes per unresolved target', () {
      expect(index.unresolvedTargets(), {'Ghost': 2, 'Other': 1});
    });

    test('unresolvedIn lists distinct targets for one note', () {
      expect(index.unresolvedIn('a'), ['Ghost']);
    });
  });
}
