import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/data/json_file_note_repository.dart';

// ignore: always_use_package_imports
import 'repository_contract.dart';

void main() {
  group('JsonFileNoteRepository', () {
    late Directory dir;

    runRepositoryContract(() async {
      dir = await Directory.systemTemp.createTemp('linked_notes_repo_');
      return JsonFileNoteRepository(Directory('${dir.path}/notes'));
    });

    tearDown(() async {
      if (dir.existsSync()) await dir.delete(recursive: true);
    });

    test('a corrupt file does not prevent other notes from loading', () async {
      final repo = JsonFileNoteRepository(Directory('${dir.path}/notes'));
      await repo.save(sampleNote('ok'));
      File('${dir.path}/notes/broken.json').writeAsStringSync('{ not json');
      File('${dir.path}/notes/empty.json').writeAsStringSync('{}');
      final loaded = await repo.loadAll();
      expect(loaded.map((n) => n.id), ['ok']);
      expect(repo.skippedFiles, hasLength(2));
    });
  });
}
