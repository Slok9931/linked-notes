import 'package:linked_notes/core/models/note.dart';
import 'package:linked_notes/data/note_repository.dart';

/// Keeps notes in memory. Useful for tests and as a reference
/// implementation of the repository contract.
class MemoryNoteRepository extends NoteRepository {
  MemoryNoteRepository([Iterable<Note> initial = const <Note>[]])
    : _notes = <String, Note>{for (final n in initial) n.id: n};

  final Map<String, Note> _notes;

  @override
  Future<List<Note>> loadAll() async => _notes.values.toList();

  @override
  Future<void> save(Note note) async {
    _notes[note.id] = note;
  }

  @override
  Future<void> delete(String id) async {
    _notes.remove(id);
  }
}
