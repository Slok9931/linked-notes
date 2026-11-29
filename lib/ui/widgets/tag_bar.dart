import 'package:linked_notes/core/models/note.dart';
import 'package:linked_notes/ui/app_scope.dart';
import 'package:linked_notes/ui/dialogs.dart';
import 'package:material_ui/material_ui.dart';

/// Shows a note's tags: explicit ones can be removed, inline `#tags` are
/// read-only, and a chip adds new explicit tags.
class TagBar extends StatelessWidget {
  const TagBar({required this.note, required this.onTagTap, super.key});

  final Note note;
  final void Function(String tag) onTagTap;

  @override
  Widget build(BuildContext context) {
    final controller = NotesScope.of(context);
    final explicit = note.tags;
    final inlineOnly = controller.tagsOf(note).difference(explicit.toSet());
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        for (final tag in explicit)
          InputChip(
            label: Text('#$tag'),
            onPressed: () => onTagTap(tag),
            onDeleted: () =>
                controller.setTags(note.id, explicit.where((t) => t != tag)),
          ),
        for (final tag in inlineOnly.toList()..sort())
          ActionChip(label: Text('#$tag'), onPressed: () => onTagTap(tag)),
        ActionChip(
          avatar: const Icon(Icons.add, size: 18),
          label: const Text('Tag'),
          onPressed: () async {
            final notes = NotesScope.read(context);
            final value = await promptText(
              context,
              title: 'Add tag',
              hint: 'e.g. project/app',
              confirmLabel: 'Add',
            );
            if (value == null) return;
            await notes.setTags(note.id, <String>[...explicit, value]);
          },
        ),
      ],
    );
  }
}
