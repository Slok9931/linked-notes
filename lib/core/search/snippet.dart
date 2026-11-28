import 'package:linked_notes/core/search/tokenizer.dart';
import 'package:linked_notes/core/text/span.dart';

/// A short piece of text with the ranges that matched the query.
class Snippet {
  const Snippet(this.text, this.highlights);

  const Snippet.plain(this.text) : highlights = const <Span>[];

  final String text;

  /// Non-overlapping ranges inside [text], sorted by position.
  final List<Span> highlights;
}

/// True when [term] (a lower-cased token) satisfies the query [terms].
/// The last query term also matches as a prefix when [prefixLast] is set.
bool tokenMatchesQuery(String term, List<String> terms, bool prefixLast) {
  for (var i = 0; i < terms.length; i++) {
    final q = terms[i];
    if (term == q) return true;
    if (prefixLast && i == terms.length - 1 && term.startsWith(q)) return true;
  }
  return false;
}

/// Highlights query matches in a short string such as a note title.
Snippet highlightText(String text, List<String> terms, bool prefixLast) {
  return Snippet(text, <Span>[
    for (final t in tokenizeWithOffsets(text))
      if (tokenMatchesQuery(t.term, terms, prefixLast)) t.span,
  ]);
}

/// Builds a snippet of roughly [maxLength] characters around the first
/// match in [body]. Falls back to the start of the body when nothing in
/// the body matches (for example a title-only match).
Snippet buildSnippet(
  String body,
  List<String> terms, {
  required bool prefixLast,
  int maxLength = 140,
}) {
  final flat = body.replaceAll(RegExp(r'\s'), ' ');
  final tokens = tokenizeWithOffsets(flat);
  final matches = <Token>[
    for (final t in tokens)
      if (tokenMatchesQuery(t.term, terms, prefixLast)) t,
  ];

  var from = 0;
  if (matches.isNotEmpty) {
    from = matches.first.start - maxLength ~/ 4;
    if (from < 0) from = 0;
    // Snap to a word boundary so the snippet doesn't start mid-word.
    while (from > 0 && from < flat.length && flat[from - 1] != ' ') {
      from--;
    }
  }
  var to = from + maxLength;
  if (to >= flat.length) {
    to = flat.length;
  } else {
    while (to < flat.length && flat[to] != ' ') {
      to++;
    }
  }

  final lead = flat.substring(from, to);
  final trimmedLeft = lead.length - lead.trimLeft().length;
  var text = lead.trim();
  final start = from + trimmedLeft;
  final prefix = start > 0 ? '…' : '';
  final suffix = to < flat.length ? '…' : '';
  final shift = prefix.length - start;
  text = '$prefix$text$suffix';

  final highlights = <Span>[
    for (final m in matches)
      if (m.start >= start && m.end <= start + text.length - prefix.length)
        Span(m.start + shift, m.end + shift),
  ];
  return Snippet(text, highlights);
}
