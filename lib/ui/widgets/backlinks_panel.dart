import 'package:linked_notes/core/links/link_index.dart';
import 'package:linked_notes/ui/app_scope.dart';
import 'package:linked_notes/ui/dialogs.dart';
import 'package:material_ui/material_ui.dart';

/// Linked mentions, unlinked mentions and unresolved links of one note.
class BacklinksPanel extends StatelessWidget {
  const BacklinksPanel({
    required this.noteId,
    required this.onOpenNote,
    super.key,
  });

  final String noteId;
  final void Function(String noteId) onOpenNote;

  @override
  Widget build(BuildContext context) {
    final controller = NotesScope.of(context);
    if (controller.byId(noteId) == null) return const SizedBox.shrink();
    final index = controller.links;
    final linked = index.linkedMentions(noteId);
    final unlinked = index.unlinkedMentions(noteId);
    final unresolved = index.unresolvedIn(noteId);

    String titleOf(Mention m) => controller.byId(m.noteId)?.title ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _Section(
          title: 'Linked mentions',
          count: linked.length,
          emptyText: 'No other note links here yet.',
          initiallyExpanded: true,
          children: <Widget>[
            for (final m in linked)
              ListTile(
                dense: true,
                title: Text(
                  titleOf(m),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  m.snippet,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => onOpenNote(m.noteId),
              ),
          ],
        ),
        _Section(
          title: 'Unlinked mentions',
          count: unlinked.length,
          emptyText: 'No plain-text mentions of this title.',
          children: <Widget>[
            for (final m in unlinked)
              ListTile(
                dense: true,
                title: Text(
                  titleOf(m),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  m.snippet,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => onOpenNote(m.noteId),
                trailing: TextButton(
                  onPressed: () async {
                    final ok = await controller.linkMention(noteId, m);
                    if (!context.mounted) return;
                    showMessage(
                      context,
                      ok ? 'Linked.' : 'That text has changed.',
                    );
                  },
                  child: const Text('Link'),
                ),
              ),
          ],
        ),
        if (unresolved.isNotEmpty)
          _Section(
            title: 'Unresolved links',
            count: unresolved.length,
            emptyText: '',
            initiallyExpanded: true,
            children: <Widget>[
              for (final target in unresolved)
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.link_off, size: 20),
                  title: Text(target),
                  trailing: TextButton(
                    onPressed: () async {
                      final note = await controller.createFromLink(target);
                      if (!context.mounted) return;
                      onOpenNote(note.id);
                    },
                    child: const Text('Create'),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.count,
    required this.emptyText,
    required this.children,
    this.initiallyExpanded = false,
  });

  final String title;
  final int count;
  final String emptyText;
  final List<Widget> children;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      initiallyExpanded: initiallyExpanded,
      shape: const Border(),
      collapsedShape: const Border(),
      tilePadding: EdgeInsets.zero,
      title: Text(
        '$title ($count)',
        style: Theme.of(context).textTheme.titleSmall,
      ),
      children: children.isEmpty
          ? <Widget>[
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    emptyText,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
            ]
          : children,
    );
  }
}
