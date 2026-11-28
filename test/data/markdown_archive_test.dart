import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/models/note.dart';
import 'package:linked_notes/data/markdown_archive.dart';

Note note(
  String id,
  String title,
  String body, {
  List<String> tags = const [],
}) => Note(
  id: id,
  title: title,
  body: body,
  createdAt: DateTime.utc(2025, 1, 1),
  updatedAt: DateTime.utc(2025, 1, 2),
  pinned: id == 'p',
  tags: tags,
);

void main() {
  late Directory dir;
  const archive = MarkdownArchive();

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('linked_notes_archive_');
  });

  tearDown(() async {
    if (dir.existsSync()) await dir.delete(recursive: true);
  });

  test('export then import round-trips notes', () async {
    final notes = [
      note('p', 'First: "note"', 'Body [[Second]]', tags: ['a', 'b/c']),
      note('2', 'Second', '# Heading\n\ntext #tag'),
    ];
    final exported = await archive.exportTo(
      Directory('${dir.path}/out'),
      notes,
    );
    expect(exported.count, 2);
    expect(exported.fileNames, ['First "note".md', 'Second.md']);

    final imported = await archive.importFrom(Directory('${dir.path}/out'));
    expect(imported.skippedFiles, isEmpty);
    final byId = {for (final n in imported.notes) n.id: n};
    expect(byId['p'], equals(notes[0]));
    expect(byId['2'], equals(notes[1]));
  });

  test('notes with the same title get distinct file names', () async {
    final result = await archive.exportTo(Directory('${dir.path}/out'), [
      note('1', 'Same', 'a'),
      note('2', 'same', 'b'),
    ]);
    expect(result.fileNames, ['Same.md', 'same (2).md']);
  });

  test(
    'plain markdown files are imported with fallbacks, recursively',
    () async {
      Directory('${dir.path}/vault/sub').createSync(recursive: true);
      File('${dir.path}/vault/Plain Note.md').writeAsStringSync('# Hi\n#idea');
      File('${dir.path}/vault/sub/Nested.markdown').writeAsStringSync('text');
      File('${dir.path}/vault/ignore.txt').writeAsStringSync('nope');

      final result = await archive.importFrom(Directory('${dir.path}/vault'));
      expect(result.notes.map((n) => n.title), ['Plain Note', 'Nested']);
      expect(result.notes.first.body, '# Hi\n#idea');
      expect(result.notes.first.id, isNotEmpty);
      expect(result.notes.first.id, isNot(result.notes.last.id));
    },
  );

  test('invalid UTF-8 files are skipped', () async {
    Directory('${dir.path}/v').createSync();
    File('${dir.path}/v/bad.md').writeAsBytesSync([0xFF, 0xFE, 0xFA]);
    File('${dir.path}/v/good.md').writeAsStringSync('ok');
    final result = await archive.importFrom(Directory('${dir.path}/v'));
    expect(result.notes.map((n) => n.title), ['good']);
    expect(result.skippedFiles, hasLength(1));
  });
}
