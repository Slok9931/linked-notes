import 'dart:convert';
import 'dart:io';

import 'package:linked_notes/core/models/note.dart';
import 'package:linked_notes/data/note_repository.dart';

/// Stores each note as `<id>.json` inside [directory].
///
/// Writes go to a temporary file first and are then renamed, so a crash
/// mid-write cannot leave a half-written note behind.
class JsonFileNoteRepository extends NoteRepository {
  JsonFileNoteRepository(this.directory);

  final Directory directory;

  File _fileFor(String id) =>
      File.fromUri(directory.uri.resolve('${Uri.encodeComponent(id)}.json'));

  @override
  Future<List<Note>> loadAll() async {
    await directory.create(recursive: true);
    final notes = <Note>[];
    await for (final entity in directory.list()) {
      if (entity is! File || !entity.path.endsWith('.json')) continue;
      final decoded = jsonDecode(await entity.readAsString());
      notes.add(Note.fromJson((decoded as Map<String, dynamic>).cast()));
    }
    return notes;
  }

  @override
  Future<void> save(Note note) async {
    await directory.create(recursive: true);
    final target = _fileFor(note.id);
    final temp = File('${target.path}.tmp');
    await temp.writeAsString(jsonEncode(note.toJson()), flush: true);
    await temp.rename(target.path);
  }

  @override
  Future<void> delete(String id) async {
    final file = _fileFor(id);
    if (file.existsSync()) await file.delete();
  }
}
