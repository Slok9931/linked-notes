import 'package:linked_notes/core/search/tokenizer.dart';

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
    final scores = <String, double>{};
    var first = true;
    for (final term in terms) {
      final postings = _postings[term] ?? const <String, _Posting>{};
      final next = <String, double>{};
      for (final entry in postings.entries) {
        if (!first && !scores.containsKey(entry.key)) continue;
        final p = entry.value;
        next[entry.key] =
            (scores[entry.key] ?? 0) + p.titleCount * 3 + p.bodyCount;
      }
      scores
        ..clear()
        ..addAll(next);
      first = false;
    }
    final hits = <SearchHit>[
      for (final e in scores.entries) SearchHit(noteId: e.key, score: e.value),
    ]..sort((a, b) => b.score.compareTo(a.score));
    return hits.length > limit ? hits.sublist(0, limit) : hits;
  }
}
