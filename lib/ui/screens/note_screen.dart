import 'dart:async';

import 'package:linked_notes/core/markdown/task_toggle.dart';
import 'package:linked_notes/core/models/note.dart';
import 'package:linked_notes/state/notes_controller.dart';
import 'package:linked_notes/ui/app_scope.dart';
import 'package:linked_notes/ui/navigation.dart';
import 'package:linked_notes/ui/note_actions.dart';
import 'package:linked_notes/ui/widgets/backlinks_panel.dart';
import 'package:linked_notes/ui/widgets/markdown_view.dart';
import 'package:linked_notes/ui/widgets/note_editor.dart';
import 'package:linked_notes/ui/widgets/quick_switcher.dart';
import 'package:linked_notes/ui/widgets/tag_bar.dart';
import 'package:material_ui/material_ui.dart';

enum _NoteMenu { rename, delete }

/// Reads or edits one note. Reading shows rendered markdown, tags and
/// backlinks; editing shows the markdown editor with autosave.
class NoteScreen extends StatefulWidget {
  const NoteScreen({
    required this.noteId,
    super.key,
    this.startEditing = false,
  });

  final String noteId;
  final bool startEditing;

  @override
  State<NoteScreen> createState() => _NoteScreenState();
}

class _NoteScreenState extends State<NoteScreen> {
  static const Duration _autosaveDelay = Duration(milliseconds: 500);

  late bool _editing = widget.startEditing;
  Timer? _saveTimer;
  String? _pendingBody;
  NotesController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller = NotesScope.read(context);
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _flush();
    super.dispose();
  }

  void _onBodyChanged(String text) {
    _pendingBody = text;
    _saveTimer?.cancel();
    _saveTimer = Timer(_autosaveDelay, _flush);
  }

  /// Writes any unsaved text to the controller immediately.
  void _flush() {
    final text = _pendingBody;
    if (text == null) return;
    _pendingBody = null;
    final controller = _controller;
    if (controller != null)
      unawaited(controller.updateBody(widget.noteId, text));
  }

  void _toggleEditing() {
    _saveTimer?.cancel();
    _flush();
    setState(() => _editing = !_editing);
  }

  Future<void> _onMenu(Note note, _NoteMenu action) async {
    switch (action) {
      case _NoteMenu.rename:
        await renameNoteFlow(context, note);
      case _NoteMenu.delete:
        final deleted = await deleteNoteFlow(context, note);
        if (deleted && mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = NotesScope.of(context);
    final note = controller.byId(widget.noteId);
    if (note == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('This note no longer exists.')),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(note.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: <Widget>[
          IconButton(
            icon: Icon(
              _editing ? Icons.visibility_outlined : Icons.edit_outlined,
            ),
            tooltip: _editing ? 'Preview' : 'Edit',
            onPressed: _toggleEditing,
          ),
          IconButton(
            icon: Icon(note.pinned ? Icons.push_pin : Icons.push_pin_outlined),
            tooltip: note.pinned ? 'Unpin' : 'Pin',
            onPressed: () => controller.togglePin(note.id),
          ),
          IconButton(
            icon: const Icon(Icons.hub_outlined),
            tooltip: 'Local graph',
            onPressed: () => openGraph(context, centerId: note.id),
          ),
          PopupMenuButton<_NoteMenu>(
            onSelected: (action) => _onMenu(note, action),
            itemBuilder: (_) => const <PopupMenuEntry<_NoteMenu>>[
              PopupMenuItem<_NoteMenu>(
                value: _NoteMenu.rename,
                child: Text('Rename'),
              ),
              PopupMenuItem<_NoteMenu>(
                value: _NoteMenu.delete,
                child: Text('Delete'),
              ),
            ],
          ),
        ],
      ),
      body: _editing
          ? NoteEditor(
              key: ValueKey<String>(note.id),
              initialText: note.body,
              autofocus: true,
              onChanged: _onBodyChanged,
              onPickNoteTitle: () =>
                  showQuickSwitcher(context, hint: 'Link to note…'),
            )
          : _buildReader(context, controller, note),
    );
  }

  Widget _buildReader(
    BuildContext context,
    NotesController controller,
    Note note,
  ) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: <Widget>[
        Text(
          note.title,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        TagBar(
          note: note,
          onTagTap: (tag) => openSearch(context, tags: <String>{tag}),
        ),
        const Divider(height: 24),
        if (note.body.trim().isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'This note is empty. Tap the pencil to start writing.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
          )
        else
          MarkdownView(
            source: note.body,
            isResolved: controller.links.isResolved,
            onOpenLink: (target) => openNoteByTitle(context, target),
            onTagTap: (tag) => openSearch(context, tags: <String>{tag}),
            onToggleTask: (index) =>
                controller.updateBody(note.id, toggleTask(note.body, index)),
          ),
        const Divider(height: 32),
        BacklinksPanel(
          noteId: note.id,
          onOpenNote: (id) => openNote(context, id),
        ),
      ],
    );
  }
}
