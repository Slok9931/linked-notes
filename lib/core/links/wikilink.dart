import 'package:linked_notes/core/text/code_ranges.dart';
import 'package:linked_notes/core/text/span.dart';

/// A `[[Target]]` or `[[Target|alias]]` reference found in a note body.
class WikiLink {
  const WikiLink({
    required this.target,
    required this.start,
    required this.end,
    this.alias,
  });

  /// Title of the note being linked to.
  final String target;

  /// Optional display text from `[[Target|alias]]`.
  final String? alias;

  /// Offsets of the full `[[...]]` token in the source text.
  final int start;
  final int end;

  /// Text that should be shown to the reader.
  String get label => alias ?? target;

  @override
  String toString() => 'WikiLink($target${alias == null ? '' : '|$alias'})';
}

final RegExp _wikiLink = RegExp(r'\[\[([^\[\]\n|]+?)(?:\|([^\[\]\n]*))?\]\]');

WikiLink? _fromMatch(Match m) {
  final target = m.group(1)!.trim();
  if (target.isEmpty) return null;
  final rawAlias = m.group(2)?.trim();
  return WikiLink(
    target: target,
    alias: (rawAlias == null || rawAlias.isEmpty) ? null : rawAlias,
    start: m.start,
    end: m.end,
  );
}

/// Parses a wikilink that starts exactly at [index], or returns null.
WikiLink? wikiLinkAt(String text, int index) {
  final m = _wikiLink.matchAsPrefix(text, index);
  return m == null ? null : _fromMatch(m);
}

/// Extracts all wikilinks from [text] in document order.
///
/// Links inside fenced code blocks and inline code are ignored.
List<WikiLink> extractWikiLinks(String text) {
  final links = <WikiLink>[];
  final code = findCodeRanges(text);
  for (final m in _wikiLink.allMatches(text)) {
    if (isInsideAny(code, m.start)) continue;
    final link = _fromMatch(m);
    if (link != null) links.add(link);
  }
  return links;
}
