/// A `[[Target]]` reference found in a note body.
class WikiLink {
  const WikiLink({
    required this.target,
    required this.start,
    required this.end,
  });

  /// Title of the note being linked to.
  final String target;

  /// Offsets of the full `[[...]]` token in the source text.
  final int start;
  final int end;

  @override
  String toString() => 'WikiLink($target @ $start-$end)';
}

final RegExp _wikiLink = RegExp(r'\[\[([^\[\]\n]+?)\]\]');

/// Extracts all wikilinks from [text] in document order.
List<WikiLink> extractWikiLinks(String text) {
  return <WikiLink>[
    for (final m in _wikiLink.allMatches(text))
      WikiLink(target: m.group(1)!.trim(), start: m.start, end: m.end),
  ];
}
