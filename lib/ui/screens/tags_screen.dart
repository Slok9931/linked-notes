import 'package:linked_notes/core/tags/tag_tree.dart';
import 'package:linked_notes/ui/app_scope.dart';
import 'package:linked_notes/ui/navigation.dart';
import 'package:material_ui/material_ui.dart';

/// Browse tags as a tree; nested tags like `project/app` expand under
/// their parent. Tapping a tag searches notes carrying it.
class TagsScreen extends StatelessWidget {
  const TagsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tree = NotesScope.of(context).tagTree;
    return Scaffold(
      appBar: AppBar(title: const Text('Tags')),
      body: tree.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No tags yet. Write #tags in a note, or nest them like #project/app.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView(
              children: <Widget>[for (final node in tree) _TagTile(node: node)],
            ),
    );
  }
}

class _TagTile extends StatelessWidget {
  const _TagTile({required this.node});

  final TagNode node;

  @override
  Widget build(BuildContext context) {
    void open() => openSearch(context, tags: <String>{node.path});
    final count = Text('${node.count}');
    if (node.children.isEmpty) {
      return ListTile(
        leading: const Icon(Icons.tag),
        title: Text(node.name),
        trailing: count,
        onTap: open,
      );
    }
    return ExpansionTile(
      shape: const Border(),
      collapsedShape: const Border(),
      leading: const Icon(Icons.tag),
      title: Row(
        children: <Widget>[
          Expanded(child: Text(node.name)),
          count,
          const SizedBox(width: 8),
        ],
      ),
      childrenPadding: const EdgeInsets.only(left: 16),
      children: <Widget>[
        ListTile(
          dense: true,
          leading: const Icon(Icons.search, size: 20),
          title: Text('All notes tagged #${node.path}'),
          onTap: open,
        ),
        for (final child in node.children) _TagTile(node: child),
      ],
    );
  }
}
