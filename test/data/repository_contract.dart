import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/models/note.dart';
import 'package:linked_notes/data/note_repository.dart';

Note sampleNote(String id, {String title = 'Title', String body = 'Body'}) =>
    Note(
      id: id,
      title: title,
      body: body,
      createdAt: DateTime.utc(2025, 1, 1),
      updatedAt: DateTime.utc(2025, 1, 2, 3, 4, 5),
      pinned: id == 'pinned',
      tags: const ['a', 'b/c'],
    );

/// Behaviour every [NoteRepository] must satisfy.
void runRepositoryContract(Future<NoteRepository> Function() create) {
  late NoteRepository repo;

  setUp(() async {
    repo = await create();
  });

  test('starts empty', () async {
    expect(await repo.loadAll(), isEmpty);
  });

  test('save then load round-trips every field', () async {
    final note = sampleNote(
      'pinned',
      title: 'Ünï "quoted"',
      body: 'a\nb\n#tag',
    );
    await repo.save(note);
    final loaded = await repo.loadAll();
    expect(loaded, hasLength(1));
    expect(loaded.single, equals(note));
  });

  test('saving the same id replaces the note', () async {
    await repo.save(sampleNote('1', body: 'old'));
    await repo.save(sampleNote('1', body: 'new'));
    final loaded = await repo.loadAll();
    expect(loaded.single.body, 'new');
  });

  test(
    'delete removes only the given note and tolerates unknown ids',
    () async {
      await repo.saveAll([sampleNote('1'), sampleNote('2')]);
      await repo.delete('1');
      await repo.delete('missing');
      expect((await repo.loadAll()).map((n) => n.id), ['2']);
    },
  );

  test('ids with unusual characters are supported', () async {
    await repo.save(sampleNote('we/ird:id?*'));
    expect((await repo.loadAll()).single.id, 'we/ird:id?*');
  });
}
