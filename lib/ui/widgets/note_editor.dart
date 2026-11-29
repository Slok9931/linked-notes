import 'package:flutter/services.dart';
import 'package:linked_notes/core/editing/text_ops.dart';
import 'package:linked_notes/core/editing/undo_stack.dart';
import 'package:material_ui/material_ui.dart';

class _UndoIntent extends Intent {
  const _UndoIntent();
}

class _RedoIntent extends Intent {
  const _RedoIntent();
}

/// A markdown text editor with a formatting toolbar and its own undo/redo
/// history (see [UndoStack]).
///
/// Keyboard undo/redo shortcuts are routed to that history instead of the
/// text field's built-in one so the toolbar buttons and shortcuts agree.
class NoteEditor extends StatefulWidget {
  const NoteEditor({
    required this.initialText,
    required this.onChanged,
    super.key,
    this.autofocus = false,
    this.onPickNoteTitle,
  });

  final String initialText;

  /// Called with the full text after every change.
  final ValueChanged<String> onChanged;

  final bool autofocus;

  /// Lets the toolbar's link button pick an existing note. Returns the
  /// title to link to, or null if cancelled.
  final Future<String?> Function()? onPickNoteTitle;

  @override
  State<NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<NoteEditor> {
  static const Duration _coalesceWindow = Duration(milliseconds: 900);

  static const Map<ShortcutActivator, Intent> _shortcuts =
      <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.keyZ, control: true): _UndoIntent(),
        SingleActivator(LogicalKeyboardKey.keyZ, meta: true): _UndoIntent(),
        SingleActivator(LogicalKeyboardKey.keyZ, control: true, shift: true):
            _RedoIntent(),
        SingleActivator(LogicalKeyboardKey.keyZ, meta: true, shift: true):
            _RedoIntent(),
        SingleActivator(LogicalKeyboardKey.keyY, control: true): _RedoIntent(),
      };

  late final TextEditingController _controller = TextEditingController(
    text: widget.initialText,
  );
  late final UndoStack<TextSnapshot> _history = UndoStack<TextSnapshot>(
    TextSnapshot.collapsed(widget.initialText, widget.initialText.length),
  );
  final FocusNode _focus = FocusNode();
  bool _applying = false;
  DateTime _lastEdit = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    _controller.addListener(_handleControllerChange);
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_handleControllerChange)
      ..dispose();
    _focus.dispose();
    super.dispose();
  }

  TextSnapshot _snapshot() {
    final value = _controller.value;
    final length = value.text.length;
    final selection = value.selection;
    if (!selection.isValid) return TextSnapshot.collapsed(value.text, length);
    return TextSnapshot(
      value.text,
      selection.start.clamp(0, length),
      selection.end.clamp(0, length),
    );
  }

  void _handleControllerChange() {
    if (_applying) return;
    final snapshot = _snapshot();
    // Selection-only changes do not create history entries.
    if (snapshot.text == _history.current.text) return;
    final now = DateTime.now();
    final burst = now.difference(_lastEdit) < _coalesceWindow;
    _lastEdit = now;
    _history.push(snapshot, coalesce: burst);
    widget.onChanged(snapshot.text);
    setState(() {});
  }

  void _apply(TextSnapshot snapshot) {
    _applying = true;
    _controller.value = TextEditingValue(
      text: snapshot.text,
      selection: TextSelection(
        baseOffset: snapshot.selectionStart,
        extentOffset: snapshot.selectionEnd,
      ),
    );
    _applying = false;
    widget.onChanged(snapshot.text);
    setState(() {});
  }

  void _undo() {
    final previous = _history.undo();
    if (previous != null) _apply(previous);
    _focus.requestFocus();
  }

  void _redo() {
    final next = _history.redo();
    if (next != null) _apply(next);
    _focus.requestFocus();
  }

  /// Applies a toolbar operation to the current text and selection.
  void _run(TextSnapshot Function(TextSnapshot) operation) {
    final current = _snapshot();
    final next = operation(current);
    if (next == current) return;
    _lastEdit = DateTime.fromMillisecondsSinceEpoch(0);
    _history.push(next);
    _apply(next);
    _focus.requestFocus();
  }

  Future<void> _insertLink() async {
    final pick = widget.onPickNoteTitle;
    if (_snapshot().hasSelection || pick == null) {
      _run(insertWikiLink);
      return;
    }
    final title = await pick();
    if (title == null || !mounted) return;
    _run((s) => insertText(s, '[[$title]]'));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: <Widget>[
        _buildToolbar(context),
        const Divider(height: 1),
        Expanded(
          child: Shortcuts(
            shortcuts: _shortcuts,
            child: Actions(
              actions: <Type, Action<Intent>>{
                _UndoIntent: CallbackAction<_UndoIntent>(
                  onInvoke: (_) {
                    _undo();
                    return null;
                  },
                ),
                _RedoIntent: CallbackAction<_RedoIntent>(
                  onInvoke: (_) {
                    _redo();
                    return null;
                  },
                ),
              },
              child: TextField(
                controller: _controller,
                focusNode: _focus,
                autofocus: widget.autofocus,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                keyboardType: TextInputType.multiline,
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.all(16),
                  hintText:
                      'Start writing…  Use [[links]], #tags and markdown.',
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildToolbar(BuildContext context) {
    Widget button(IconData icon, String tooltip, VoidCallback? onPressed) {
      return IconButton(
        icon: Icon(icon),
        tooltip: tooltip,
        visualDensity: VisualDensity.compact,
        onPressed: onPressed,
      );
    }

    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: <Widget>[
            button(Icons.undo, 'Undo', _history.canUndo ? _undo : null),
            button(Icons.redo, 'Redo', _history.canRedo ? _redo : null),
            const SizedBox(height: 24, child: VerticalDivider()),
            button(
              Icons.format_bold,
              'Bold',
              () => _run((s) => wrapSelection(s, '**', '**')),
            ),
            button(
              Icons.format_italic,
              'Italic',
              () => _run((s) => wrapSelection(s, '*', '*')),
            ),
            button(
              Icons.code,
              'Inline code',
              () => _run((s) => wrapSelection(s, '`', '`')),
            ),
            button(
              Icons.title,
              'Heading',
              () => _run((s) => toggleLinePrefix(s, '## ')),
            ),
            button(
              Icons.format_list_bulleted,
              'Bullet list',
              () => _run((s) => toggleLinePrefix(s, '- ')),
            ),
            button(
              Icons.check_box_outlined,
              'Checkbox',
              () => _run((s) => toggleLinePrefix(s, '- [ ] ')),
            ),
            button(
              Icons.format_quote,
              'Quote',
              () => _run((s) => toggleLinePrefix(s, '> ')),
            ),
            button(Icons.link, 'Link to note', _insertLink),
            button(Icons.tag, 'Tag', () => _run((s) => insertText(s, '#'))),
          ],
        ),
      ),
    );
  }
}
