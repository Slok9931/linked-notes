import 'package:linked_notes/core/text/span.dart';

final RegExp _fence = RegExp(r'^ {0,3}(`{3,}|~{3,})');

/// Finds regions of [text] that are code: fenced code blocks and inline
/// code spans. Link and tag parsing must ignore these regions.
List<Span> findCodeRanges(String text) {
  final spans = <Span>[];
  var offset = 0;
  String? openFence;
  var fenceStart = 0;

  while (offset <= text.length) {
    var lineEnd = text.indexOf('\n', offset);
    final hasNewline = lineEnd != -1;
    if (!hasNewline) lineEnd = text.length;
    final line = text.substring(offset, lineEnd);
    final nextOffset = hasNewline ? lineEnd + 1 : lineEnd + 1;

    final match = _fence.firstMatch(line);
    if (openFence == null) {
      if (match != null) {
        openFence = match.group(1)!;
        fenceStart = offset;
      } else {
        _inlineSpans(line, offset, spans);
      }
    } else if (match != null &&
        match.group(1)![0] == openFence[0] &&
        match.group(1)!.length >= openFence.length &&
        line.trim().length == match.group(1)!.length) {
      spans.add(Span(fenceStart, lineEnd));
      openFence = null;
    }
    offset = nextOffset;
  }
  if (openFence != null) {
    spans.add(Span(fenceStart, text.length));
  }
  return spans;
}

void _inlineSpans(String line, int base, List<Span> out) {
  var i = 0;
  while (i < line.length) {
    if (line[i] != '`') {
      i++;
      continue;
    }
    var run = 0;
    while (i + run < line.length && line[i + run] == '`') {
      run++;
    }
    final closer = '`' * run;
    var search = i + run;
    var found = -1;
    while (search < line.length) {
      final at = line.indexOf(closer, search);
      if (at == -1) break;
      var end = at + run;
      // Make sure the closing run has exactly the same length.
      if (end < line.length && line[end] == '`') {
        while (end < line.length && line[end] == '`') {
          end++;
        }
        search = end;
        continue;
      }
      found = at;
      break;
    }
    if (found == -1) {
      i += run;
    } else {
      out.add(Span(base + i, base + found + run));
      i = found + run;
    }
  }
}
