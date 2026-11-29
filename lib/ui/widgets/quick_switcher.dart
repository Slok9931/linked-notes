import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:linked_notes/core/search/fuzzy.dart';
import 'package:linked_notes/ui/app_scope.dart';
import 'package:material_ui/material_ui.dart';

/// Command-palette style note picker with fuzzy title search.
///
/// Resolves to the chosen note's title, or to the typed text when the user
/// picks "Create ...". Resolves to null when dismissed.
Future<String?> showQuickSwitcher(
  BuildContext context, {
  String hint = 'Jump to note…',
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _QuickSwitcher(hint: hint),
  );
}

class _QuickSwitcher extends StatefulWidget {
  const _QuickSwitcher({required this.hint});

  final String hint;

  @override
  State<_QuickSwitcher> createState() => _QuickSwitcherState();
}

class _QuickSwitcherState extends State<_QuickSwitcher> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';
  int _selected = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _move(int delta, int rowCount) {
    if (rowCount == 0) return;
    setState(() => _selected = (_selected + delta).clamp(0, rowCount - 1));
  }

  @override
  Widget build(BuildContext context) {
    final notes = NotesScope.of(context);
    final results = notes.quickSwitch(_query);
    final typed = _query.trim();
    final canCreate = typed.isNotEmpty && !notes.links.isResolved(typed);
    final rowCount = results.length + (canCreate ? 1 : 0);
    final selected = rowCount == 0 ? 0 : math.min(_selected, rowCount - 1);

    void choose(int index) {
      if (index < results.length) {
        Navigator.of(context).pop(results[index].item.title);
      } else {
        Navigator.of(context).pop(typed);
      }
    }

    return Dialog(
      alignment: Alignment.topCenter,
      insetPadding: const EdgeInsets.fromLTRB(16, 64, 16, 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 460),
        child: CallbackShortcuts(
          bindings: <ShortcutActivator, VoidCallback>{
            const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
                _move(1, rowCount),
            const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
                _move(-1, rowCount),
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: TextField(
                  controller: _controller,
                  autofocus: true,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: widget.hint,
                    border: InputBorder.none,
                  ),
                  onChanged: (value) => setState(() {
                    _query = value;
                    _selected = 0;
                  }),
                  onSubmitted: (_) {
                    if (rowCount > 0) choose(selected);
                  },
                ),
              ),
              const Divider(),
              Flexible(
                child: rowCount == 0
                    ? const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('No notes yet.'),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: rowCount,
                        itemBuilder: (context, i) {
                          if (i >= results.length) {
                            return ListTile(
                              dense: true,
                              selected: i == selected,
                              leading: const Icon(Icons.add),
                              title: Text('Create "$typed"'),
                              onTap: () => choose(i),
                            );
                          }
                          return ListTile(
                            dense: true,
                            selected: i == selected,
                            leading: Icon(
                              results[i].item.pinned
                                  ? Icons.push_pin
                                  : Icons.description_outlined,
                              size: 20,
                            ),
                            title: _MatchedTitle(
                              title: results[i].item.title,
                              match: results[i].match,
                            ),
                            onTap: () => choose(i),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A title with fuzzy-matched characters emphasised.
class _MatchedTitle extends StatelessWidget {
  const _MatchedTitle({required this.title, required this.match});

  final String title;
  final FuzzyMatch match;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    final hits = match.positions.toSet();
    return Text.rich(
      TextSpan(
        children: <InlineSpan>[
          for (var i = 0; i < title.length; i++)
            TextSpan(
              text: title[i],
              style: hits.contains(i)
                  ? TextStyle(fontWeight: FontWeight.w800, color: color)
                  : null,
            ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
