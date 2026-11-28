import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/models/note.dart';
import 'package:linked_notes/data/memory_note_repository.dart';
import 'package:linked_notes/state/notes_controller.dart';

void main() {
  late NotesController c;

  setUp(() async {
    c = NotesController(MemoryNoteRepository());
    await c.load();
  });

  group('links and graph', () {
    test('backlinks update when notes change', () async {
      final a = await c.createNote(title: 'Alpha');
      final b = await c.createNote(title: 'Beta', body: 'no link yet');
      expect(c.links.linkedMentions(a.id), isEmpty);
      await c.updateBody(b.id, 'now [[Alpha]]');
      expect(c.links.linkedMentions(a.id).single.noteId, b.id);
      expect(c.graph.edges, hasLength(1));
    });

    test('createFromLink creates an unresolved target once', () async {
      await c.createNote(title: 'Src', body: '[[Ghost]]');
      expect(c.links.unresolvedTargets().keys, ['Ghost']);
      final ghost = await c.createFromLink('Ghost');
      expect(ghost.title, 'Ghost');
      expect(c.links.unresolvedTargets(), isEmpty);
      final again = await c.createFromLink('ghost');
      expect(again.id, ghost.id);
      expect(c.noteCount, 2);
    });
  });

  group('linking mentions', () {
    test('converts an unlinked mention into a wikilink with alias', () async {
      final t = await c.createNote(title: 'Graph Theory');
      final s = await c.createNote(
        title: 'Src',
        body: 'We study graph theory here.',
      );
      final mention = c.links.unlinkedMentions(t.id).single;
      expect(await c.linkMention(t.id, mention), isTrue);
      expect(
        c.byId(s.id)!.body,
        'We study [[Graph Theory|graph theory]] here.',
      );
      expect(c.links.unlinkedMentions(t.id), isEmpty);
      expect(c.links.linkedMentions(t.id), hasLength(1));
    });

    test('uses a plain link when the spelling already matches', () async {
      final t = await c.createNote(title: 'Dart');
      final s = await c.createNote(title: 'Src', body: 'I like Dart.');
      await c.linkMention(t.id, c.links.unlinkedMentions(t.id).single);
      expect(c.byId(s.id)!.body, 'I like [[Dart]].');
    });

    test('refuses stale mentions', () async {
      final t = await c.createNote(title: 'Dart');
      final s = await c.createNote(title: 'Src', body: 'I like Dart.');
      final mention = c.links.unlinkedMentions(t.id).single;
      await c.updateBody(s.id, 'Totally different text.');
      expect(await c.linkMention(t.id, mention), isFalse);
    });
  });

  group('tags', () {
    test('combines explicit and inline tags', () async {
      final a = await c.createNote(title: 'A', body: 'text #project/app');
      await c.setTags(a.id, ['idea']);
      await c.createNote(title: 'B', body: '#project/web and `#code`');
      expect(c.tagsOf(c.byId(a.id)!), {'idea', 'project/app'});
      final tree = c.tagTree;
      expect(tree.map((t) => t.path), ['idea', 'project']);
      expect(tree.last.count, 2);
    });
  });

  group('search', () {
    test('index follows edits and deletions', () async {
      final a = await c.createNote(title: 'Garden', body: 'tomatoes');
      expect(c.search('tomatoes').single.noteId, a.id);
      await c.updateBody(a.id, 'roses');
      expect(c.search('tomatoes'), isEmpty);
      expect(c.search('roses'), hasLength(1));
      await c.delete(a.id);
      expect(c.search('roses'), isEmpty);
    });

    test('search finds renamed titles and honours tag filters', () async {
      final a = await c.createNote(title: 'Old', body: 'x #work');
      await c.createNote(title: 'Other', body: 'x');
      await c.rename(a.id, 'Fresh');
      expect(c.search('fresh').single.noteId, a.id);
      expect(c.search('x', tags: {'work'}).single.noteId, a.id);
    });

    test('quick switcher is fuzzy and defaults to all notes', () async {
      await c.createNote(title: 'Graph Theory');
      await c.createNote(title: 'Grocery list');
      expect(c.quickSwitch('').length, 2);
      expect(c.quickSwitch('gt').first.item.title, 'Graph Theory');
      expect(c.quickSwitch('zzz'), isEmpty);
    });
  });

  group('import and export', () {
    late Directory dir;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('linked_notes_ctrl_');
    });

    tearDown(() async {
      if (dir.existsSync()) await dir.delete(recursive: true);
    });

    test('export then import into a fresh controller', () async {
      await c.createNote(title: 'One', body: 'see [[Two]] #t');
      await c.createNote(title: 'Two', body: 'x');
      expect(await c.exportTo(Directory('${dir.path}/out')), 2);

      final other = NotesController(MemoryNoteRepository());
      await other.load();
      final summary = await other.importFrom(Directory('${dir.path}/out'));
      expect(summary.added, 2);
      expect(other.noteCount, 2);
      expect(
        other.links.linkedMentions(other.links.resolve('Two')!.id),
        hasLength(1),
      );
    });

    test('importing twice skips unchanged notes and title clashes', () async {
      await c.createNote(title: 'One');
      await c.exportTo(Directory('${dir.path}/out'));
      final again = await c.importFrom(Directory('${dir.path}/out'));
      expect(again.added, 0);
      expect(again.skipped, 1);

      final clash = Note(
        id: 'other-id',
        title: 'one',
        body: '',
        createdAt: DateTime.utc(2030),
        updatedAt: DateTime.utc(2030),
      );
      expect((await c.importNotes([clash])).skipped, 1);
      expect(c.noteCount, 1);
    });

    test('a newer imported copy replaces the existing note', () async {
      final n = await c.createNote(title: 'One', body: 'old');
      final newer = n.copyWith(
        body: 'new',
        updatedAt: n.updatedAt.add(const Duration(days: 1)),
      );
      final summary = await c.importNotes([newer]);
      expect(summary.updated, 1);
      expect(c.byId(n.id)!.body, 'new');
    });
  });
}
