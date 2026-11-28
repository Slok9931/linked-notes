import 'dart:math' as math;

import 'package:linked_notes/core/search/snippet.dart';
import 'package:linked_notes/core/search/tokenizer.dart';
import 'package:linked_notes/core/tags/tag_parser.dart';
import 'package:linked_notes/core/text/normalize.dart';

/// The data the index needs about one note.
class SearchDocument {
  const SearchDocument({
    required this.id,
    required this.title,
    required this.body,
    required this.updatedAt,
    this.tags = const <String>{},
  });

  final String id;
  final String title;
  final String body;
  final DateTime updatedAt;
  final Set<String> tags;
}

/// One ranked search result.
class SearchHit {
  const SearchHit({
    required this.noteId,
    required this.score,
    this.title = const Snippet.plain(''),
    this.snippet = const Snippet.plain(''),
    this.titleMatched = false,
  });

  final String noteId;
  final double score;

  /// The note title with matching words highlighted.
  final Snippet title;

  /// A body excerpt around the first match, with highlights.
  final Snippet snippet;

  /// Whether the query matched the title.
  final bool titleMatched;
}

class _Posting {
  int titleCount = 0;
  int bodyCount = 0;
}

/// BM25 parameters and the weight given to title matches.
const double _k1 = 1.2;
const double _b = 0.75;
const double _titleWeight = 3;
const double _prefixWeight = 0.6;

class _Doc {
  _Doc(this.doc, this.bodyLength);

  final SearchDocument doc;
  final int bodyLength;
}

/// An in-memory inverted index. Pure Dart.
class SearchIndex {
  final Map<String, Map<String, _Posting>> _postings =
      <String, Map<String, _Posting>>{};
  final Map<String, _Doc> _docs = <String, _Doc>{};

  int get documentCount => _docs.length;

  /// Adds or replaces a document.
  void upsert(SearchDocument doc) {
    remove(doc.id);
    _sortedTerms = null;
    final bodyTokens = tokenize(doc.body);
    _docs[doc.id] = _Doc(doc, bodyTokens.length);
    for (final term in tokenize(doc.title)) {
      _posting(term, doc.id).titleCount++;
    }
    for (final term in bodyTokens) {
      _posting(term, doc.id).bodyCount++;
    }
  }

  void remove(String id) {
    final existing = _docs.remove(id);
    if (existing == null) return;
    _sortedTerms = null;
    final terms = <String>{
      ...tokenize(existing.doc.title),
      ...tokenize(existing.doc.body),
    };
    for (final term in terms) {
      final postings = _postings[term];
      if (postings == null) continue;
      postings.remove(id);
      if (postings.isEmpty) _postings.remove(term);
    }
  }

  void clear() {
    _postings.clear();
    _docs.clear();
    _sortedTerms = null;
  }

  _Posting _posting(String term, String id) => _postings
      .putIfAbsent(term, () => <String, _Posting>{})
      .putIfAbsent(id, _Posting.new);

  /// Returns documents containing every query term, best first.
  ///
  /// The last term is matched as a prefix unless the query ends in
  /// whitespace, which makes the index usable for search-as-you-type.
  ///
  /// When [tags] is given only notes carrying every filter tag (or a tag
  /// nested beneath it) are returned. With an empty query the tag filter
  /// alone selects notes, ordered by recency.
  List<SearchHit> search(
    String query, {
    Set<String> tags = const <String>{},
    int limit = 50,
  }) {
    final filters = tags.map(normalizeTag).where((t) => t.isNotEmpty).toSet();
    final terms = tokenize(query);
    final prefixLast = !RegExp(r'\s$').hasMatch(query);
    if (terms.isEmpty) {
      if (filters.isEmpty) return const <SearchHit>[];
      final all = <SearchHit>[
        for (final d in _docs.values)
          if (_matchesTags(d.doc, filters))
            SearchHit(
              noteId: d.doc.id,
              score: 0,
              title: Snippet.plain(d.doc.title),
              snippet: buildSnippet(
                d.doc.body,
                const <String>[],
                prefixLast: false,
              ),
            ),
      ]..sort(_byScore);
      return all.length > limit ? all.sublist(0, limit) : all;
    }
    final total = _docs.length;
    final avgLength = _averageBodyLength();

    Map<String, double>? scores;
    for (var i = 0; i < terms.length; i++) {
      final termScores = _scoreTerm(
        terms[i],
        prefix: prefixLast && i == terms.length - 1,
        total: total,
        avgLength: avgLength,
      );
      if (scores == null) {
        scores = termScores;
      } else {
        final previous = scores;
        scores = <String, double>{
          for (final e in previous.entries)
            if (termScores.containsKey(e.key))
              e.key: e.value + termScores[e.key]!,
        };
      }
      if (scores.isEmpty) return const <SearchHit>[];
    }

    final phrase = terms.join(' ');
    final hits = <SearchHit>[
      for (final e in scores!.entries)
        if (_matchesTags(_docs[e.key]!.doc, filters))
          _makeHit(
            _docs[e.key]!.doc,
            e.value + _titleBonus(_docs[e.key]!.doc.title, phrase),
            terms,
            prefixLast,
          ),
    ]..sort(_byScore);
    return hits.length > limit ? hits.sublist(0, limit) : hits;
  }

  /// Scores every document for one query term. Exact matches count fully;
  /// prefix expansions count for less. A document keeps its best score.
  Map<String, double> _scoreTerm(
    String term, {
    required bool prefix,
    required int total,
    required double avgLength,
  }) {
    final out = <String, double>{};

    void accumulate(String indexed, double weight) {
      final postings = _postings[indexed];
      if (postings == null) return;
      final df = postings.length;
      final idf = math.log(1 + (total - df + 0.5) / (df + 0.5));
      for (final entry in postings.entries) {
        final p = entry.value;
        final length = _docs[entry.key]!.bodyLength;
        final norm = _k1 * (1 - _b + _b * length / avgLength);
        final body = p.bodyCount * (_k1 + 1) / (p.bodyCount + norm);
        final title = p.titleCount * (_k1 + 1) / (p.titleCount + _k1);
        final score = weight * idf * (body + _titleWeight * title);
        final existing = out[entry.key];
        if (existing == null || score > existing) out[entry.key] = score;
      }
    }

    accumulate(term, 1);
    if (prefix) {
      for (final indexed in _termsWithPrefix(term)) {
        if (indexed != term) accumulate(indexed, _prefixWeight);
      }
    }
    return out;
  }

  SearchHit _makeHit(
    SearchDocument doc,
    double score,
    List<String> terms,
    bool prefixLast,
  ) {
    final title = highlightText(doc.title, terms, prefixLast);
    return SearchHit(
      noteId: doc.id,
      score: score,
      title: title,
      titleMatched: title.highlights.isNotEmpty,
      snippet: buildSnippet(doc.body, terms, prefixLast: prefixLast),
    );
  }

  bool _matchesTags(SearchDocument doc, Set<String> filters) {
    for (final f in filters) {
      if (!doc.tags.any((t) => tagMatchesFilter(t, f))) return false;
    }
    return true;
  }

  List<String>? _sortedTerms;

  Iterable<String> _termsWithPrefix(String prefix) sync* {
    final sorted = _sortedTerms ??= (_postings.keys.toList()..sort());
    var lo = 0;
    var hi = sorted.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (sorted[mid].compareTo(prefix) < 0) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    for (var i = lo; i < sorted.length && sorted[i].startsWith(prefix); i++) {
      yield sorted[i];
    }
  }

  double _averageBodyLength() {
    if (_docs.isEmpty) return 1;
    var sum = 0;
    for (final d in _docs.values) {
      sum += d.bodyLength;
    }
    return math.max(1, sum / _docs.length);
  }

  /// Rewards titles that equal or start with the whole query.
  double _titleBonus(String title, String phrase) {
    final t = tokenize(title).join(' ');
    if (t == phrase) return 5;
    if (t.startsWith(phrase)) return 2;
    return 0;
  }

  int _byScore(SearchHit a, SearchHit b) {
    final c = b.score.compareTo(a.score);
    if (c != 0) return c;
    final ad = _docs[a.noteId]!.doc;
    final bd = _docs[b.noteId]!.doc;
    final recency = bd.updatedAt.compareTo(ad.updatedAt);
    return recency != 0
        ? recency
        : normalizeTitle(ad.title).compareTo(normalizeTitle(bd.title));
  }
}
