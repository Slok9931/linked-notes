import 'dart:math' as math;

import 'package:linked_notes/core/search/tokenizer.dart';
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
  const SearchHit({required this.noteId, required this.score});

  final String noteId;
  final double score;
}

class _Posting {
  int titleCount = 0;
  int bodyCount = 0;
}

/// BM25 parameters and the weight given to title matches.
const double _k1 = 1.2;
const double _b = 0.75;
const double _titleWeight = 3;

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
  }

  _Posting _posting(String term, String id) => _postings
      .putIfAbsent(term, () => <String, _Posting>{})
      .putIfAbsent(id, _Posting.new);

  /// Returns documents containing every query term, best first.
  List<SearchHit> search(String query, {int limit = 50}) {
    final terms = tokenize(query);
    if (terms.isEmpty) return const <SearchHit>[];
    final total = _docs.length;
    final avgLength = _averageBodyLength();
    final scores = <String, double>{};
    var first = true;
    for (final term in terms) {
      final postings = _postings[term] ?? const <String, _Posting>{};
      final df = postings.length;
      final idf = math.log(1 + (total - df + 0.5) / (df + 0.5));
      final next = <String, double>{};
      for (final entry in postings.entries) {
        if (!first && !scores.containsKey(entry.key)) continue;
        final p = entry.value;
        final length = _docs[entry.key]!.bodyLength;
        final norm = _k1 * (1 - _b + _b * length / avgLength);
        final body = p.bodyCount * (_k1 + 1) / (p.bodyCount + norm);
        final title = p.titleCount * (_k1 + 1) / (p.titleCount + _k1);
        next[entry.key] =
            (scores[entry.key] ?? 0) + idf * (body + _titleWeight * title);
      }
      scores
        ..clear()
        ..addAll(next);
      first = false;
    }
    final phrase = terms.join(' ');
    final hits = <SearchHit>[
      for (final e in scores.entries)
        SearchHit(
          noteId: e.key,
          score: e.value + _titleBonus(_docs[e.key]!.doc.title, phrase),
        ),
    ]..sort(_byScore);
    return hits.length > limit ? hits.sublist(0, limit) : hits;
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
