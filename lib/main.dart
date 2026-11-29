import 'dart:io';

import 'package:linked_notes/data/json_file_note_repository.dart';
import 'package:linked_notes/data/settings_store.dart';
import 'package:linked_notes/state/notes_controller.dart';
import 'package:linked_notes/state/settings_controller.dart';
import 'package:linked_notes/state/welcome_notes.dart';
import 'package:linked_notes/ui/app.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final documents = await getApplicationDocumentsDirectory();
  final sep = Platform.pathSeparator;
  final root = '${documents.path}${sep}linked_notes';

  final notes = NotesController(
    JsonFileNoteRepository(Directory('$root${sep}notes')),
  );
  final settings = SettingsController(
    JsonFileSettingsStore(File('$root${sep}settings.json')),
  );
  await Future.wait(<Future<void>>[notes.load(), settings.load()]);
  if (!settings.settings.welcomeSeeded) {
    await seedWelcomeNotes(notes);
    await settings.markWelcomeSeeded();
  }

  runApp(
    LinkedNotesApp(
      notes: notes,
      settings: settings,
      exportDirectory: '$root${sep}export',
      importDirectory: '$root${sep}import',
    ),
  );
}
