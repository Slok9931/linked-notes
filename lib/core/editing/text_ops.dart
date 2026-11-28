/// An editor state: text plus a normalised selection (`start <= end`).
class TextSnapshot {
  const TextSnapshot(this.text, this.selectionStart, this.selectionEnd)
    : assert(selectionStart <= selectionEnd, 'selection must be ordered');

  TextSnapshot.collapsed(String text, int offset) : this(text, offset, offset);

  final String text;
  final int selectionStart;
  final int selectionEnd;

  bool get hasSelection => selectionEnd > selectionStart;

  String get selectedText => text.substring(selectionStart, selectionEnd);

  @override
  bool operator ==(Object other) =>
      other is TextSnapshot &&
      other.text == text &&
      other.selectionStart == selectionStart &&
      other.selectionEnd == selectionEnd;

  @override
  int get hashCode => Object.hash(text, selectionStart, selectionEnd);

  @override
  String toString() => 'TextSnapshot("$text", $selectionStart-$selectionEnd)';
}

/// Wraps the selection in [before]/[after] (e.g. `**`), or removes the
/// wrapping when the selection is already wrapped. With no selection the
/// markers are inserted and the cursor is placed between them.
TextSnapshot wrapSelection(TextSnapshot s, String before, String after) {
  final start = s.selectionStart;
  final end = s.selectionEnd;
  final text = s.text;

  final wrapped =
      start >= before.length &&
      end + after.length <= text.length &&
      text.substring(start - before.length, start) == before &&
      text.substring(end, end + after.length) == after;

  if (wrapped && s.hasSelection) {
    final out =
        text.substring(0, start - before.length) +
        text.substring(start, end) +
        text.substring(end + after.length);
    return TextSnapshot(out, start - before.length, end - before.length);
  }

  final out =
      '${text.substring(0, start)}$before${text.substring(start, end)}$after${text.substring(end)}';
  return TextSnapshot(out, start + before.length, end + before.length);
}

/// Wraps the selection in `[[` and `]]`, creating a wikilink.
TextSnapshot insertWikiLink(TextSnapshot s) => wrapSelection(s, '[[', ']]');

/// Toggles [prefix] (for example `- `, `> `, `- [ ] `, `# `) on every line
/// touched by the selection. If all lines already start with the prefix it
/// is removed; otherwise it is added to the lines that lack it.
TextSnapshot toggleLinePrefix(TextSnapshot s, String prefix) {
  final text = s.text;
  final start = s.selectionStart;
  var end = s.selectionEnd;
  if (end > start && end > 0 && text[end - 1] == '\n') end--;

  final firstLineStart = start == 0 ? 0 : text.lastIndexOf('\n', start - 1) + 1;
  var lastLineEnd = text.indexOf('\n', end);
  if (lastLineEnd == -1) lastLineEnd = text.length;

  final lines = text.substring(firstLineStart, lastLineEnd).split('\n');
  final allPrefixed = lines.every((l) => l.startsWith(prefix));

  var firstDelta = 0;
  var totalDelta = 0;
  final rewritten = <String>[];
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    int delta;
    String next;
    if (allPrefixed) {
      next = line.substring(prefix.length);
      delta = -prefix.length;
    } else if (line.startsWith(prefix)) {
      next = line;
      delta = 0;
    } else {
      next = '$prefix$line';
      delta = prefix.length;
    }
    if (i == 0) firstDelta = delta;
    totalDelta += delta;
    rewritten.add(next);
  }

  final out =
      text.substring(0, firstLineStart) +
      rewritten.join('\n') +
      text.substring(lastLineEnd);

  int clamp(int v) => v < firstLineStart ? firstLineStart : v;
  final newStart = clamp(start + firstDelta);
  final newEnd = s.hasSelection ? clamp(s.selectionEnd + totalDelta) : newStart;
  return TextSnapshot(out, newStart, newEnd < newStart ? newStart : newEnd);
}

/// Replaces the selection with [insert] and puts the cursor after it.
TextSnapshot insertText(TextSnapshot s, String insert) {
  final out =
      s.text.substring(0, s.selectionStart) +
      insert +
      s.text.substring(s.selectionEnd);
  return TextSnapshot.collapsed(out, s.selectionStart + insert.length);
}
