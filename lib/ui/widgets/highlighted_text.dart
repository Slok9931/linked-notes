import 'package:linked_notes/core/search/snippet.dart';
import 'package:material_ui/material_ui.dart';

/// Renders a [Snippet] with its matched ranges emphasised.
class HighlightedText extends StatelessWidget {
  const HighlightedText(this.snippet, {super.key, this.style, this.maxLines});

  final Snippet snippet;
  final TextStyle? style;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final base = style ?? DefaultTextStyle.of(context).style;
    final scheme = Theme.of(context).colorScheme;
    final highlight = TextStyle(
      fontWeight: FontWeight.w700,
      color: scheme.onPrimaryContainer,
      backgroundColor: scheme.primaryContainer,
    );
    final text = snippet.text;
    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final h in snippet.highlights) {
      final start = h.start.clamp(cursor, text.length);
      final end = h.end.clamp(start, text.length);
      if (end <= start) continue;
      if (start > cursor)
        spans.add(TextSpan(text: text.substring(cursor, start)));
      spans.add(TextSpan(text: text.substring(start, end), style: highlight));
      cursor = end;
    }
    if (cursor < text.length) spans.add(TextSpan(text: text.substring(cursor)));
    return Text.rich(
      TextSpan(style: base, children: spans),
      maxLines: maxLines,
      overflow: maxLines == null ? TextOverflow.clip : TextOverflow.ellipsis,
    );
  }
}
