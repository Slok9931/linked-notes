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

  /// Reads every `.md` / `.markdown` file under [directory] (recursively).
  ///
  /// Files with front matter keep their id, title, dates, pin state and
  /// tags; plain files take their title from the file name and their date
  /// from the file's modification time.
  Future<ImportResult> importFrom(Directory directory) async {
    final notes = <Note>[];
    final skipped = <String>[];
    final files = <File>[];
    await for (final entity in directory.list(recursive: true)) {
      if (entity is! File) continue;
      final lower = entity.path.toLowerCase();
      if (lower.endsWith('.md') || lower.endsWith('.markdown')) {
        files.add(entity);
      }
    }
    files.sort((a, b) => a.path.compareTo(b.path));
    for (final file in files) {
      try {
        final content = await file.readAsString();
        notes.add(
          decodeNoteMarkdown(
            content,
            fallbackTitle: _titleFromPath(file.path),
            fallbackDate: await file.lastModified(),
          ),
        );
      } on FileSystemException {
        skipped.add(file.path);
      } on FormatException {
        // Not valid UTF-8 text.
        skipped.add(file.path);
      }
    }
    return ImportResult(notes, skipped);
  }

  static String _titleFromPath(String path) {
    final name = path.split(RegExp(r'[\\/]')).last;
    final dot = name.lastIndexOf('.');
    return dot > 0 ? name.substring(0, dot) : name;
  }
}
