import 'dart:io';

import 'package:linked_notes/core/models/note.dart';
import 'package:linked_notes/state/notes_controller.dart';
import 'package:linked_notes/ui/app_scope.dart';
import 'package:linked_notes/ui/dialogs.dart';
import 'package:material_ui/material_ui.dart';

/// Asks for a new title and renames [note], reporting problems.
Future<void> renameNoteFlow(BuildContext context, Note note) async {
  final controller = NotesScope.read(context);
  final title = await promptText(
    context,
    title: 'Rename note',
    initialValue: note.title,
    confirmLabel: 'Rename',
  );
  if (title == null || !context.mounted) return;
  final result = await controller.rename(note.id, title);
  if (!context.mounted) return;
  switch (result) {
    case RenameResult.renamed:
      showMessage(context, 'Renamed. Links to this note were updated.');
    case RenameResult.duplicate:
      showMessage(context, 'Another note already has that title.');
    case RenameResult.empty:
      showMessage(context, 'The title cannot be empty.');
    case RenameResult.unchanged:
      break;
  }
}

/// Confirms and deletes [note]. Returns true when it was deleted.
Future<bool> deleteNoteFlow(BuildContext context, Note note) async {
  final controller = NotesScope.read(context);
  final ok = await confirm(
    context,
    title: 'Delete note?',
    message: '"${note.title}" will be deleted. Links to it become unresolved.',
    confirmLabel: 'Delete',
  );
  if (!ok) return false;
  await controller.delete(note.id);
  return true;
}

/// Prompts for a folder and exports all notes there as markdown files.
Future<void> exportFlow(BuildContext context) async {
  final controller = NotesScope.read(context);
  final path = await promptText(
    context,
    title: 'Export to folder',
    initialValue: AppPaths.of(context).exportDirectory,
    hint: 'Folder path',
    confirmLabel: 'Export',
  );
  if (path == null || path.trim().isEmpty || !context.mounted) return;
  try {
    final count = await controller.exportTo(Directory(path.trim()));
    if (!context.mounted) return;
    showMessage(context, 'Exported $count notes to ${path.trim()}');
  } on FileSystemException catch (e) {
    if (!context.mounted) return;
    showMessage(context, 'Export failed: ${e.message}');
  }
}

/// Prompts for a folder and imports the markdown files found in it.
Future<void> importFlow(BuildContext context) async {
  final controller = NotesScope.read(context);
  final path = await promptText(
    context,
    title: 'Import from folder',
    initialValue: AppPaths.of(context).importDirectory,
    hint: 'Folder with .md files',
    confirmLabel: 'Import',
  );
  if (path == null || path.trim().isEmpty || !context.mounted) return;
  final directory = Directory(path.trim());
  if (!directory.existsSync()) {
    showMessage(context, 'That folder does not exist.');
    return;
  }
  try {
    final summary = await controller.importFrom(directory);
    if (!context.mounted) return;
    showMessage(
      context,
      'Imported ${summary.added} new, ${summary.updated} updated, '
      '${summary.skipped} skipped'
      '${summary.unreadable > 0 ? ', ${summary.unreadable} unreadable' : ''}.',
    );
  } on FileSystemException catch (e) {
    if (!context.mounted) return;
    showMessage(context, 'Import failed: ${e.message}');
  }
}
