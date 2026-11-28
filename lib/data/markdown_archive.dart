import 'dart:io';

import 'package:linked_notes/core/export/file_names.dart';
import 'package:linked_notes/core/export/note_markdown.dart';
import 'package:linked_notes/core/models/note.dart';

/// Outcome of [MarkdownArchive.exportTo].
class ExportResult {
  const ExportResult(this.fileNames);

  /// Names of the files that were written.
  final List<String> fileNames;

  int get count => fileNames.length;
}

/// Outcome of [MarkdownArchive.importFrom].
class ImportResult {
  const ImportResult(this.notes, this.skippedFiles);

  final List<Note> notes;

  /// Paths of `.md` files that could not be read.
  final List<String> skippedFiles;
}

/// Exports notes to, and imports notes from, a folder of `.md` files with
/// front matter, so notes stay portable and readable in other editors.
class MarkdownArchive {
  const MarkdownArchive();

  /// Writes every note to `<directory>/<title>.md`.
  Future<ExportResult> exportTo(
    Directory directory,
    Iterable<Note> notes,
  ) async {
    await directory.create(recursive: true);
    final used = <String>{};
    final names = <String>[];
    for (final note in notes) {
      final name = uniqueMarkdownFileName(note.title, used);
      final file = File('${directory.path}${Platform.pathSeparator}$name');
      await file.writeAsString(encodeNoteMarkdown(note), flush: true);
      names.add(name);
    }
    return ExportResult(names);
  }
}
