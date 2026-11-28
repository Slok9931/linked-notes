import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/models/note.dart';
import 'package:linked_notes/data/memory_note_repository.dart';
import 'package:linked_notes/data/settings_store.dart';
import 'package:linked_notes/state/notes_controller.dart';
import 'package:linked_notes/state/settings_controller.dart';
import 'package:linked_notes/ui/app.dart';

Note makeNote(String id, String title, String body, {int minute = 0}) => Note(
  id: id,
  title: title,
  body: body,
  createdAt: DateTime.utc(2025, 1, 1, 0, minute),
  updatedAt: DateTime.utc(2025, 1, 1, 0, minute),
);

class TestEnv {
  TestEnv(this.notes, this.settings);

  final NotesController notes;
  final SettingsController settings;
}

/// Pumps the whole app on top of in-memory storage.
Future<TestEnv> pumpApp(
  WidgetTester tester, {
  List<Note> notes = const <Note>[],
}) async {
  final controller = NotesController(MemoryNoteRepository(notes));
  await tester.runAsync(controller.load);
  final settings = SettingsController(MemorySettingsStore());
  await tester.pumpWidget(
    LinkedNotesApp(notes: controller, settings: settings),
  );
  await tester.pumpAndSettle();
  return TestEnv(controller, settings);
}
