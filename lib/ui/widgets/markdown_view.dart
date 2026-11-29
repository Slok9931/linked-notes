import 'package:flutter/gestures.dart';
import 'package:linked_notes/core/markdown/ast.dart';
import 'package:linked_notes/core/markdown/block_parser.dart';
import 'package:linked_notes/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

const TextStyle _mono = TextStyle(
  fontFamily: 'monospace',
  fontFamilyFallback: <String>['Menlo', 'Consolas', 'Courier New'],
);

/// Renders markdown with the app's own parser. Wikilinks are tappable;
/// unresolved ones are styled differently and handled by the caller.
class MarkdownView extends StatefulWidget {
  const MarkdownView({
    required this.source,
    required this.isResolved,
    required this.onOpenLink,
    super.key,
    this.onTagTap,
    this.onToggleTask,
  });

  final String source;

  /// Whether a wikilink target points at an existing note.
  final bool Function(String title) isResolved;

  /// Called with the link target when a wikilink is tapped.
  final void Function(String target) onOpenLink;

  final void Function(String tag)? onTagTap;

  /// Called with the document-order index of a tapped checkbox.
  final void Function(int index)? onToggleTask;

  @override
  State<MarkdownView> createState() => _MarkdownViewState();
}

class _MarkdownViewState extends State<MarkdownView> {
  late List<Block> _blocks = parseMarkdown(widget.source);
  final List<GestureRecognizer> _recognizers = <GestureRecognizer>[];
  var _taskIndex = 0;

  @override
  void didUpdateWidget(MarkdownView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source) {
      _blocks = parseMarkdown(widget.source);
    }
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();
    _taskIndex = 0;
    final children = <Widget>[
      for (final block in _blocks) _buildBlock(context, block, topLevel: true),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  Widget _buildBlock(
    BuildContext context,
    Block block, {
    required bool topLevel,
  }) {
    final theme = Theme.of(context);
    final colors = context.noteColors;
    switch (block) {
      case HeadingBlock():
        final style = switch (block.level) {
          1 => theme.textTheme.headlineMedium,
          2 => theme.textTheme.headlineSmall,
          3 => theme.textTheme.titleLarge,
          4 => theme.textTheme.titleMedium,
          _ => theme.textTheme.titleSmall,
        };
        return Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Text.rich(
            TextSpan(
              style: style?.copyWith(fontWeight: FontWeight.w700),
              children: _spans(context, block.children),
            ),
          ),
        );
      case ParagraphBlock():
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text.rich(
            TextSpan(
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
              children: _spans(context, block.children),
            ),
          ),
        );
      case CodeBlock():
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colors.codeBackground,
            borderRadius: BorderRadius.circular(8),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Text(
              block.code,
              style: _mono.copyWith(
                fontSize: 13,
                height: 1.4,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        );
      case ListBlock():
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _listRows(context, block, topLevel: topLevel),
          ),
        );
      case BlockquoteBlock():
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.only(left: 12),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: theme.colorScheme.outline, width: 3),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (final child in block.children)
                _buildBlock(context, child, topLevel: false),
            ],
          ),
        );
      case RuleBlock():
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Divider(),
        );
    }
  }

  List<Widget> _listRows(
    BuildContext context,
    ListBlock block, {
    required bool topLevel,
  }) {
    final theme = Theme.of(context);
    final rows = <Widget>[];
    var counter = 0;
    for (final item in block.items) {
      counter++;
      final isTask = item.checked != null;
      final taskIndex = isTask && topLevel ? _taskIndex++ : -1;
      final checked = item.checked ?? false;
      final Widget marker;
      if (isTask) {
        final toggle = widget.onToggleTask;
        marker = SizedBox(
          width: 28,
          height: 28,
          child: Checkbox(
            value: checked,
            visualDensity: VisualDensity.compact,
            onChanged: topLevel && toggle != null
                ? (_) => toggle(taskIndex)
                : null,
          ),
        );
      } else if (block.ordered) {
        marker = SizedBox(
          width: 28,
          child: Text(
            '${item.number ?? counter}.',
            style: theme.textTheme.bodyLarge,
          ),
        );
      } else {
        marker = SizedBox(
          width: 20,
          child: Text('•', style: theme.textTheme.bodyLarge),
        );
      }
      final base = theme.textTheme.bodyLarge?.copyWith(
        height: 1.5,
        color: checked ? theme.colorScheme.outline : null,
        decoration: checked ? TextDecoration.lineThrough : null,
      );
      rows.add(
        Padding(
          padding: EdgeInsets.only(left: 18.0 * item.depth, bottom: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              marker,
              Expanded(
                child: Text.rich(
                  TextSpan(
                    style: base,
                    children: _spans(context, item.children),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return rows;
  }

  List<InlineSpan> _spans(BuildContext context, List<Inline> inlines) {
    final colors = context.noteColors;
    final theme = Theme.of(context);
    return <InlineSpan>[
      for (final inline in inlines)
        switch (inline) {
          TextInline() => TextSpan(text: inline.text),
          BoldInline() => TextSpan(
            style: const TextStyle(fontWeight: FontWeight.w700),
            children: _spans(context, inline.children),
          ),
          ItalicInline() => TextSpan(
            style: const TextStyle(fontStyle: FontStyle.italic),
            children: _spans(context, inline.children),
          ),
          CodeInline() => TextSpan(
            text: inline.code,
            style: _mono.copyWith(
              fontSize: 14,
              backgroundColor: colors.codeBackground,
            ),
          ),
          WikiLinkInline() => _wikiLinkSpan(inline, colors),
          TagInline() => _tagSpan(inline, colors, theme),
        },
    ];
  }

  InlineSpan _wikiLinkSpan(WikiLinkInline link, NoteColors colors) {
    final resolved = widget.isResolved(link.target);
    final recognizer = TapGestureRecognizer()
      ..onTap = () => widget.onOpenLink(link.target);
    _recognizers.add(recognizer);
    return TextSpan(
      text: link.label,
      recognizer: recognizer,
      style: TextStyle(
        color: resolved ? colors.wikiLink : colors.unresolvedLink,
        fontWeight: FontWeight.w500,
        decoration: TextDecoration.underline,
        decorationStyle: resolved
            ? TextDecorationStyle.solid
            : TextDecorationStyle.dashed,
        decorationColor: resolved ? colors.wikiLink : colors.unresolvedLink,
      ),
    );
  }

  InlineSpan _tagSpan(TagInline tag, NoteColors colors, ThemeData theme) {
    final onTap = widget.onTagTap;
    TapGestureRecognizer? recognizer;
    if (onTap != null) {
      recognizer = TapGestureRecognizer()..onTap = () => onTap(tag.tag);
      _recognizers.add(recognizer);
    }
    return TextSpan(
      text: '#${tag.tag}',
      recognizer: recognizer,
      style: TextStyle(color: colors.tag, fontWeight: FontWeight.w500),
    );
  }
}
