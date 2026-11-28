import 'package:linked_notes/core/models/note.dart';

/// Storage abstraction for notes. Implementations can persist to JSON files,
/// a database, a cloud service, etc. without the rest of the app changing.
abstract class NoteRepository {
  /// Loads every stored note. Order is unspecified.
  Future<List<Note>> loadAll();

  /// Creates or replaces a note (matched by id).
  Future<void> save(Note note);

  /// Removes a note. Deleting an unknown id is not an error.
  Future<void> delete(String id);

  /// Saves many notes. Implementations may override for efficiency.
  Future<void> saveAll(Iterable<Note> notes) async {
    for (final note in notes) {
      await save(note);
    }
  }
}
