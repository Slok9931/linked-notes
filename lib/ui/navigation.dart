import 'package:linked_notes/ui/app_scope.dart';
import 'package:linked_notes/ui/screens/graph_screen.dart';
import 'package:linked_notes/ui/screens/note_screen.dart';
import 'package:linked_notes/ui/screens/search_screen.dart';
import 'package:linked_notes/ui/screens/tags_screen.dart';
import 'package:linked_notes/ui/widgets/quick_switcher.dart';
import 'package:material_ui/material_ui.dart';

Future<void> openNote(
  BuildContext context,
  String noteId, {
  bool startEditing = false,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => NoteScreen(noteId: noteId, startEditing: startEditing),
    ),
  );
}

Future<void> openSearch(
  BuildContext context, {
  Set<String> tags = const <String>{},
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(builder: (_) => SearchScreen(initialTags: tags)),
  );
}

Future<void> openTags(BuildContext context) {
  return Navigator.of(
    context,
  ).push<void>(MaterialPageRoute<void>(builder: (_) => const TagsScreen()));
}

Future<void> openGraph(BuildContext context, {String? centerId}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(builder: (_) => GraphScreen(centerId: centerId)),
  );
}

/// Opens the note called [title]. If it does not exist yet it is created
/// first, which is what tapping an unresolved `[[link]]` does.
Future<void> openNoteByTitle(BuildContext context, String title) async {
  final controller = NotesScope.read(context);
  final isNew = controller.links.resolve(title) == null;
  final note = await controller.createFromLink(title);
  if (!context.mounted) return;
  await openNote(context, note.id, startEditing: isNew);
}

/// Shows the quick switcher and opens the chosen (or newly created) note.
Future<void> openQuickSwitcher(BuildContext context) async {
  final title = await showQuickSwitcher(context);
  if (title == null || !context.mounted) return;
  await openNoteByTitle(context, title);
}
