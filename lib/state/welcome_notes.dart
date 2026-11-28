import 'package:linked_notes/state/notes_controller.dart';

/// Creates a few linked starter notes that explain the app. Does nothing if
/// the collection already has notes. Returns whether notes were created.
Future<bool> seedWelcomeNotes(NotesController controller) async {
  if (controller.noteCount > 0) return false;
  final welcome = await controller.createNote(
    title: 'Welcome',
    body:
        '# Welcome to Linked Notes\n\n'
        'Notes connect through **wikilinks**. Try these:\n\n'
        '- [ ] Open [[Writing with links]]\n'
        '- [ ] Open the graph view from the toolbar\n'
        '- [ ] Press Ctrl/Cmd+K to jump to any note\n\n'
        'Tags look like #getting-started and can be nested, e.g. #guide/basics.',
  );
  await controller.createNote(
    title: 'Writing with links',
    body:
        '# Writing with links\n\n'
        'Type `[[Note title]]` to link, or `[[Note title|shown text]]` to '
        'use an alias. A link to a missing note, like [[A note to write later]], '
        'is shown dashed - tap it to create the note.\n\n'
        '> Backlinks appear at the bottom of the note you linked to.\n\n'
        'Back to [[${welcome.title}]]. #guide/basics',
  );
  return true;
}
