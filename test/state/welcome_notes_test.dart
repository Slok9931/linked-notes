import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/data/memory_note_repository.dart';
import 'package:linked_notes/state/notes_controller.dart';
import 'package:linked_notes/state/welcome_notes.dart';

void main() {
  test('seeds linked starter notes once', () async {
    final c = NotesController(MemoryNoteRepository());
    await c.load();
    expect(await seedWelcomeNotes(c), isTrue);
    expect(c.noteCount, 2);

    final welcome = c.links.resolve('Welcome')!;
    expect(c.links.linkedMentions(welcome.id), hasLength(1));
    expect(c.links.unresolvedTargets().keys, ['A note to write later']);
    expect(
      c.tagTree.map((t) => t.path),
      containsAll(['getting-started', 'guide']),
    );

    expect(await seedWelcomeNotes(c), isFalse);
    expect(c.noteCount, 2);
  });
}
