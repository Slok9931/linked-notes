import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/models/note.dart';
import 'package:linked_notes/data/memory_note_repository.dart';
import 'package:linked_notes/state/notes_controller.dart';

/// A repository whose saves can be made to fail.
class FlakyRepository extends MemoryNoteRepository {
  bool failing = false;

  @override
  Future<void> save(Note note) async {
    if (failing) throw StateError('disk full');
    await super.save(note);
  }
}

void main() {
  late MemoryNoteRepository repo;
  late NotesController c;
  var tick = 0;
  var idCounter = 0;

  setUp(() async {
    tick = 0;
    idCounter = 0;
    repo = MemoryNoteRepository();
    c = NotesController(
      repo,
      clock: () => DateTime.utc(2025, 1, 1).add(Duration(minutes: tick++)),
      idGenerator: () => 'id${idCounter++}',
    );
    await c.load();
  });

  group('creating and listing', () {
    test('creates notes and persists them', () async {
      final n = await c.createNote(title: 'Hello', body: 'World');
      expect(c.byId(n.id)?.body, 'World');
      expect((await repo.loadAll()).single.title, 'Hello');
      expect(c.noteCount, 1);
    });

    test('blank titles become Untitled and stay unique', () async {
      final a = await c.createNote();
      final b = await c.createNote(title: '  ');
      final d = await c.createNote(title: 'untitled');
      expect(a.title, 'Untitled');
      expect(b.title, 'Untitled 2');
      expect(d.title, 'untitled 3');
    });

    test('load restores notes from the repository', () async {
      await repo.save(
        Note(
          id: 'x',
          title: 'Stored',
          body: '',
          createdAt: DateTime.utc(2024),
          updatedAt: DateTime.utc(2024),
        ),
      );
      await c.load();
      expect(c.byId('x')?.title, 'Stored');
    });

    test('lists pinned first, then most recent', () async {
      final a = await c.createNote(title: 'A');
      final b = await c.createNote(title: 'B');
      final d = await c.createNote(title: 'D');
      expect(c.notes.map((n) => n.id), [d.id, b.id, a.id]);
      await c.togglePin(a.id);
      expect(c.notes.first.id, a.id);
    });

    test('notifies listeners on changes', () async {
      var calls = 0;
      c.addListener(() => calls++);
      await c.createNote(title: 'x');
      expect(calls, greaterThan(0));
    });
  });

  group('editing', () {
    test('updateBody bumps updatedAt and persists', () async {
      final n = await c.createNote(title: 'A');
      await c.updateBody(n.id, 'new');
      final after = c.byId(n.id)!;
      expect(after.body, 'new');
      expect(after.updatedAt.isAfter(n.updatedAt), isTrue);
      expect((await repo.loadAll()).single.body, 'new');
    });

    test('updateBody with identical text is a no-op', () async {
      final n = await c.createNote(title: 'A', body: 'same');
      await c.updateBody(n.id, 'same');
      expect(c.byId(n.id)!.updatedAt, n.updatedAt);
    });

    test('togglePin keeps updatedAt', () async {
      final n = await c.createNote(title: 'A');
      await c.togglePin(n.id);
      expect(c.byId(n.id)!.pinned, isTrue);
      expect(c.byId(n.id)!.updatedAt, n.updatedAt);
    });

    test('setTags normalises and de-duplicates', () async {
      final n = await c.createNote(title: 'A');
      await c.setTags(n.id, ['#Foo', 'foo', ' ', 'Bar/Baz']);
      expect(c.byId(n.id)!.tags, ['foo', 'bar/baz']);
    });

    test('delete removes from memory and storage', () async {
      final n = await c.createNote(title: 'A');
      await c.delete(n.id);
      expect(c.byId(n.id), isNull);
      expect(await repo.loadAll(), isEmpty);
    });

    test('save failures are reported, not thrown', () async {
      final flaky = FlakyRepository();
      final fc = NotesController(flaky);
      await fc.load();
      flaky.failing = true;
      await fc.createNote(title: 'A');
      expect(fc.saveError, contains('disk full'));
      flaky.failing = false;
      await fc.createNote(title: 'B');
      expect(fc.saveError, isNull);
    });
  });

  group('renaming', () {
    test('rewrites incoming links including aliases', () async {
      final a = await c.createNote(title: 'Alpha', body: 'self [[alpha]]');
      final b = await c.createNote(
        title: 'Beta',
        body: '[[Alpha]] [[Alpha|a]]',
      );
      final r = await c.rename(a.id, 'Omega');
      expect(r, RenameResult.renamed);
      expect(c.byId(a.id)!.title, 'Omega');
      expect(c.byId(a.id)!.body, 'self [[Omega]]');
      expect(c.byId(b.id)!.body, '[[Omega]] [[Omega|a]]');
      expect(c.links.linkedMentions(a.id), hasLength(2));
      final stored = {for (final n in await repo.loadAll()) n.id: n};
      expect(stored[b.id]!.body, '[[Omega]] [[Omega|a]]');
    });

    test('rejects blank and duplicate titles', () async {
      final a = await c.createNote(title: 'Alpha');
      await c.createNote(title: 'Beta');
      expect(await c.rename(a.id, '  '), RenameResult.empty);
      expect(await c.rename(a.id, 'beta'), RenameResult.duplicate);
      expect(await c.rename(a.id, 'Alpha'), RenameResult.unchanged);
      expect(c.byId(a.id)!.title, 'Alpha');
    });

    test('changing only the case of a title is allowed', () async {
      final a = await c.createNote(title: 'alpha');
      expect(await c.rename(a.id, 'Alpha'), RenameResult.renamed);
    });
  });
}
