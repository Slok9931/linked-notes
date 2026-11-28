import 'package:linked_notes/core/markdown/ast.dart';
import 'package:linked_notes/core/markdown/inline_parser.dart';

final RegExp _fenceOpen = RegExp(r'^ {0,3}(`{3,}|~{3,})[ \t]*([^`\s]*)');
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
    final paragraph = <String>[];
    while (i < lines.length &&
        lines[i].trim().isNotEmpty &&
        _heading.firstMatch(lines[i]) == null &&
        _fenceOpen.firstMatch(lines[i]) == null) {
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
