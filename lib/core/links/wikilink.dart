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

/// Extracts all wikilinks from [text] in document order.
List<WikiLink> extractWikiLinks(String text) {
  final links = <WikiLink>[];
  for (final m in _wikiLink.allMatches(text)) {
    final target = m.group(1)!.trim();
    if (target.isEmpty) continue;
    final rawAlias = m.group(2)?.trim();
    links.add(
      WikiLink(
        target: target,
        alias: (rawAlias == null || rawAlias.isEmpty) ? null : rawAlias,
        start: m.start,
        end: m.end,
      ),
    );
  }
  return links;
}
