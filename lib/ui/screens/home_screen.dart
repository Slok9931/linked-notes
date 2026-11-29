import 'package:linked_notes/core/models/note.dart';
import 'package:linked_notes/data/settings_store.dart';
import 'package:linked_notes/ui/app_scope.dart';
import 'package:linked_notes/ui/navigation.dart';
import 'package:linked_notes/ui/note_actions.dart';
import 'package:linked_notes/ui/widgets/note_tile.dart';
import 'package:linked_notes/ui/widgets/save_error_banner.dart';
import 'package:material_ui/material_ui.dart';

enum _TileAction { pin, rename, delete }

/// The list of all notes with quick access to search, tags and the graph.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _createNote(BuildContext context) async {
    final controller = NotesScope.read(context);
    final note = await controller.createNote();
    if (!context.mounted) return;
    await openNote(context, note.id, startEditing: true);
  }

  Future<void> _onTileAction(
    BuildContext context,
    Note note,
    _TileAction action,
  ) async {
    switch (action) {
      case _TileAction.pin:
        await NotesScope.read(context).togglePin(note.id);
      case _TileAction.rename:
        await renameNoteFlow(context, note);
      case _TileAction.delete:
        await deleteNoteFlow(context, note);
    }
  }

  Future<void> _onMenu(BuildContext context, String value) async {
    final settings = SettingsScope.read(context);
    switch (value) {
      case 'theme-system':
        await settings.setTheme(ThemeChoice.system);
      case 'theme-light':
        await settings.setTheme(ThemeChoice.light);
      case 'theme-dark':
        await settings.setTheme(ThemeChoice.dark);
      case 'import':
        await importFlow(context);
      case 'export':
        await exportFlow(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = NotesScope.of(context);
    final theme = SettingsScope.of(context).theme;
    final notes = controller.notes;

    PopupMenuEntry<String> themeItem(
      String value,
      String label,
      ThemeChoice t,
    ) {
      return CheckedPopupMenuItem<String>(
        value: value,
        checked: theme == t,
        child: Text(label),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Linked Notes'),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'Search',
            onPressed: () => openSearch(context),
          ),
          IconButton(
            icon: const Icon(Icons.bolt),
            tooltip: 'Quick switcher (Ctrl/Cmd+K)',
            onPressed: () => openQuickSwitcher(context),
          ),
          IconButton(
            icon: const Icon(Icons.hub_outlined),
            tooltip: 'Graph view',
            onPressed: () => openGraph(context),
          ),
          IconButton(
            icon: const Icon(Icons.tag),
            tooltip: 'Tags',
            onPressed: () => openTags(context),
          ),
          PopupMenuButton<String>(
            onSelected: (value) => _onMenu(context, value),
            itemBuilder: (_) => <PopupMenuEntry<String>>[
              themeItem(
                'theme-system',
                'Theme: follow system',
                ThemeChoice.system,
              ),
              themeItem('theme-light', 'Theme: light', ThemeChoice.light),
              themeItem('theme-dark', 'Theme: dark', ThemeChoice.dark),
              const PopupMenuDivider(),
              const PopupMenuItem<String>(
                value: 'import',
                child: Text('Import markdown folder…'),
              ),
              const PopupMenuItem<String>(
                value: 'export',
                child: Text('Export as markdown folder…'),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          const SaveErrorBanner(),
          Expanded(
            child: !controller.isLoaded
                ? const Center(child: CircularProgressIndicator())
                : notes.isEmpty
                ? _EmptyState(onCreate: () => _createNote(context))
                : ListView.builder(
                    itemCount: notes.length,
                    itemBuilder: (context, index) {
                      final note = notes[index];
                      return NoteTile(
                        note: note,
                        onTap: () => openNote(context, note.id),
                        trailing: PopupMenuButton<_TileAction>(
                          onSelected: (a) => _onTileAction(context, note, a),
                          itemBuilder: (_) => <PopupMenuEntry<_TileAction>>[
                            PopupMenuItem<_TileAction>(
                              value: _TileAction.pin,
                              child: Text(note.pinned ? 'Unpin' : 'Pin'),
                            ),
                            const PopupMenuItem<_TileAction>(
                              value: _TileAction.rename,
                              child: Text('Rename'),
                            ),
                            const PopupMenuItem<_TileAction>(
                              value: _TileAction.delete,
                              child: Text('Delete'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _createNote(context),
        icon: const Icon(Icons.add),
        label: const Text('New note'),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.hub_outlined,
              size: 64,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text('No notes yet', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text(
              'Write a note and connect ideas with [[wikilinks]].',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add),
              label: const Text('Create your first note'),
            ),
          ],
        ),
      ),
    );
  }
}
