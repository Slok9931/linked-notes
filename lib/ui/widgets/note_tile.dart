import 'package:linked_notes/core/models/note.dart';
import 'package:linked_notes/core/text/dates.dart';
import 'package:linked_notes/core/text/preview.dart';
import 'package:material_ui/material_ui.dart';

/// One row of the note list.
class NoteTile extends StatelessWidget {
  const NoteTile({
    required this.note,
    required this.onTap,
    super.key,
    this.trailing,
  });

  final Note note;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final preview = plainPreview(note.body);
    final date = formatShortDate(note.updatedAt.toLocal(), DateTime.now());
    return ListTile(
      onTap: onTap,
      leading: Icon(
        note.pinned ? Icons.push_pin : Icons.description_outlined,
        color: note.pinned ? theme.colorScheme.primary : null,
      ),
      title: Text(note.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        preview.isEmpty ? date : '$date · $preview',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: trailing,
    );
  }
}
