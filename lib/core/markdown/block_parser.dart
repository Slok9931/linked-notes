import 'package:linked_notes/core/markdown/ast.dart';
import 'package:linked_notes/core/markdown/inline_parser.dart';

final RegExp _fenceOpen = RegExp(r'^ {0,3}(`{3,}|~{3,})[ \t]*([^`\s]*)');
final RegExp _listItem = RegExp(r'^([ \t]*)([-*+]|\d{1,9}[.)])[ \t]+(.*)$');
final RegExp _task = RegExp(r'^\[([ xX])\][ \t]+(.*)$');
final RegExp _rule = RegExp(r'^ {0,3}([-*_])(?:[ \t]*\1){2,}[ \t]*$');
final RegExp _quote = RegExp(r'^ {0,3}>[ ]?(.*)$');
final RegExp _heading = RegExp(
  r'^ {0,3}(#{1,6})[ \t]+(.*?)(?:[ \t]+#+)?[ \t]*$',
);

/// Parses a markdown document into a list of blocks.
List<Block> parseMarkdown(String source) {
  final lines = source.replaceAll('\r\n', '\n').split('\n');
  final blocks = <Block>[];
  var i = 0;
  while (i < lines.length) {
    final line = lines[i];
    if (line.trim().isEmpty) {
      i++;
      continue;
    }
    if (_rule.hasMatch(line)) {
      blocks.add(const RuleBlock());
      i++;
      continue;
    }
    if (_quote.hasMatch(line)) {
      final quoted = <String>[];
      while (i < lines.length) {
        final q = _quote.firstMatch(lines[i]);
        if (q == null) break;
        quoted.add(q.group(1)!);
        i++;
      }
      blocks.add(BlockquoteBlock(parseMarkdown(quoted.join('\n'))));
      continue;
    }
    final fence = _fenceOpen.firstMatch(line);
    if (fence != null) {
      i = _readFence(lines, i, fence, blocks);
      continue;
    }
    final heading = _heading.firstMatch(line);
    if (heading != null) {
      blocks.add(
        HeadingBlock(
          level: heading.group(1)!.length,
          children: parseInlines(heading.group(2)!),
        ),
      );
      i++;
      continue;
    }
    if (_listItem.hasMatch(line)) {
      i = _readList(lines, i, blocks);
      continue;
    }
    final paragraph = <String>[];
    while (i < lines.length &&
        lines[i].trim().isNotEmpty &&
        _heading.firstMatch(lines[i]) == null &&
        _fenceOpen.firstMatch(lines[i]) == null &&
        !_rule.hasMatch(lines[i]) &&
        !_quote.hasMatch(lines[i]) &&
        !_listItem.hasMatch(lines[i])) {
      paragraph.add(lines[i].trim());
      i++;
    }
    blocks.add(ParagraphBlock(parseInlines(paragraph.join('\n'))));
  }
  return blocks;
}

/// Reads a fenced code block starting at [start]; returns the next line index.
int _readFence(List<String> lines, int start, Match open, List<Block> out) {
  final marker = open.group(1)!;
  final language = open.group(2)!;
  final body = <String>[];
  var i = start + 1;
  while (i < lines.length) {
    final t = lines[i].trim();
    if (t.length >= marker.length &&
        t[0] == marker[0] &&
        t.split('').every((ch) => ch == marker[0])) {
      i++;
      break;
    }
    body.add(lines[i]);
    i++;
  }
  out.add(
    CodeBlock(
      code: body.join('\n'),
      language: language.isEmpty ? null : language,
    ),
  );
  return i;
}

/// Reads consecutive list items (blank lines between items are tolerated).
int _readList(List<String> lines, int start, List<Block> out) {
  final items = <ListItem>[];
  final first = _listItem.firstMatch(lines[start])!;
  final ordered = RegExp(r'^\d').hasMatch(first.group(2)!);
  var i = start;
  // Indent widths of the currently open nesting levels.
  final indents = <int>[];
  while (i < lines.length) {
    var probe = i;
    while (probe < lines.length && lines[probe].trim().isEmpty) {
      probe++;
    }
    if (probe >= lines.length) break;
    final m = _listItem.firstMatch(lines[probe]);
    if (m == null) break;
    i = probe;
    final indent = m.group(1)!.replaceAll('\t', '  ').length;
    final marker = m.group(2)!;
    var content = m.group(3)!;
    bool? checked;
    final task = _task.firstMatch(content);
    if (task != null) {
      checked = task.group(1) != ' ';
      content = task.group(2)!;
    }
    while (indents.isNotEmpty && indents.last > indent) {
      indents.removeLast();
    }
    if (indents.isEmpty || indents.last < indent) indents.add(indent);
    items.add(
      ListItem(
        depth: indents.length - 1,
        number: RegExp(r'^\d').hasMatch(marker)
            ? int.parse(marker.substring(0, marker.length - 1))
            : null,
        checked: checked,
        children: parseInlines(content.trim()),
      ),
    );
    i++;
  }
  out.add(ListBlock(items: items, ordered: ordered));
  return i;
}
