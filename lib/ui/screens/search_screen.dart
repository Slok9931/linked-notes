import 'package:linked_notes/ui/app_scope.dart';
import 'package:linked_notes/ui/navigation.dart';
import 'package:linked_notes/ui/widgets/highlighted_text.dart';
import 'package:material_ui/material_ui.dart';

/// Full-text search with highlighted snippets and tag filters.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.initialTags = const <String>{}});

  final Set<String> initialTags;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _query = TextEditingController();
  late final Set<String> _tags = <String>{...widget.initialTags};

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = NotesScope.of(context);
    final theme = Theme.of(context);
    final hits = controller.search(_query.text, tags: _tags);
    final allTags = controller.noteIdsByTag.keys.toList()..sort();
    final idle = _query.text.trim().isEmpty && _tags.isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _query,
          autofocus: widget.initialTags.isEmpty,
          decoration: const InputDecoration(
            hintText: 'Search notes…',
            border: InputBorder.none,
          ),
          onChanged: (_) => setState(() {}),
        ),
        actions: <Widget>[
          if (_query.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear),
              tooltip: 'Clear',
              onPressed: () => setState(_query.clear),
            ),
        ],
      ),
      body: Column(
        children: <Widget>[
          if (allTags.isNotEmpty)
            SizedBox(
              height: 52,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                itemCount: allTags.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final tag = allTags[index];
                  return FilterChip(
                    label: Text('#$tag'),
                    selected: _tags.contains(tag),
                    onSelected: (selected) => setState(() {
                      if (selected) {
                        _tags.add(tag);
                      } else {
                        _tags.remove(tag);
                      }
                    }),
                  );
                },
              ),
            ),
          const Divider(height: 1),
          Expanded(
            child: idle
                ? const _Hint(
                    'Type to search titles and text, or pick tags to filter.',
                  )
                : hits.isEmpty
                ? const _Hint('No matching notes.')
                : ListView.separated(
                    itemCount: hits.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final hit = hits[index];
                      return ListTile(
                        title: HighlightedText(
                          hit.title,
                          style: theme.textTheme.titleMedium,
                          maxLines: 1,
                        ),
                        subtitle: hit.snippet.text.isEmpty
                            ? null
                            : HighlightedText(
                                hit.snippet,
                                style: theme.textTheme.bodyMedium,
                                maxLines: 3,
                              ),
                        onTap: () => openNote(context, hit.noteId),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(text, textAlign: TextAlign.center),
      ),
    );
  }
}
