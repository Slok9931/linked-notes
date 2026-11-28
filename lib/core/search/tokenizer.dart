import 'package:linked_notes/core/text/span.dart';

final RegExp _wordPattern = RegExp(r'[\p{L}\p{N}]+', unicode: true);

/// A lower-cased word and where it occurs in the source text.
class Token {
  const Token(this.term, this.start, this.end);

  final String term;
  final int start;
  final int end;

  Span get span => Span(start, end);

  @override
  String toString() => 'Token($term@$start)';
}

/// Splits [text] into lower-cased alphanumeric tokens with offsets.
List<Token> tokenizeWithOffsets(String text) {
  return <Token>[
    for (final m in _wordPattern.allMatches(text))
      Token(m.group(0)!.toLowerCase(), m.start, m.end),
  ];
}

/// Splits [text] into lower-cased alphanumeric terms.
List<String> tokenize(String text) =>
    tokenizeWithOffsets(text).map((t) => t.term).toList();
