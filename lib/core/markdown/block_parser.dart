import 'package:linked_notes/core/markdown/ast.dart';
import 'package:linked_notes/core/markdown/inline_parser.dart';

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
        _heading.firstMatch(lines[i]) == null) {
      paragraph.add(lines[i].trim());
      i++;
    }
    blocks.add(ParagraphBlock(parseInlines(paragraph.join('\n'))));
  }
  return blocks;
}
