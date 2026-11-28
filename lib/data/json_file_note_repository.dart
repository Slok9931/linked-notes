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

  final List<String> _skipped = <String>[];

  /// Paths of files that could not be read during the last [loadAll].
  List<String> get skippedFiles => List<String>.unmodifiable(_skipped);

  File _fileFor(String id) =>
      File('${directory.path}${Platform.pathSeparator}${_encodeId(id)}.json');

  /// Percent-encodes everything except `[A-Za-z0-9._-]` so any id maps to a
  /// valid file name on every platform.
  static String _encodeId(String id) {
    final out = StringBuffer();
    for (final byte in utf8.encode(id)) {
      final c = byte;
      final safe =
          (c >= 0x30 && c <= 0x39) ||
          (c >= 0x41 && c <= 0x5A) ||
          (c >= 0x61 && c <= 0x7A) ||
          c == 0x2E ||
          c == 0x5F ||
          c == 0x2D;
      out.write(
        safe
            ? String.fromCharCode(c)
            : '%${c.toRadixString(16).toUpperCase().padLeft(2, '0')}',
      );
    }
    return out.toString();
  }

  @override
  Future<List<Note>> loadAll() async {
    await directory.create(recursive: true);
    _skipped.clear();
    final notes = <Note>[];
    await for (final entity in directory.list()) {
      if (entity is! File || !entity.path.endsWith('.json')) continue;
      try {
        final decoded = jsonDecode(await entity.readAsString());
        if (decoded is! Map<String, dynamic>) {
          throw const FormatException('Expected a JSON object.');
        }
        notes.add(Note.fromJson(decoded.cast<String, Object?>()));
      } on FormatException {
        _skipped.add(entity.path);
      } on FileSystemException {
        _skipped.add(entity.path);
      }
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
