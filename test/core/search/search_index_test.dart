import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/search/search_index.dart';

SearchDocument doc(
  String id,
  String title,
  String body, {
  Set<String> tags = const <String>{},
  int minute = 0,
}) => SearchDocument(
  id: id,
  title: title,
  body: body,
  tags: tags,
  updatedAt: DateTime.utc(2025, 1, 1, 0, minute),
);

List<String> ids(List<SearchHit> hits) => hits.map((h) => h.noteId).toList();

void main() {
  late SearchIndex index;

  setUp(() {
    index = SearchIndex()
      ..upsert(doc('1', 'Flutter basics', 'Widgets and state management.'))
      ..upsert(doc('2', 'Shopping list', 'Buy milk. Flutter is not on it.'))
      ..upsert(doc('3', 'Dart notes', 'Dart powers Flutter. Flutter flutter.'))
      ..upsert(doc('4', 'Gardening', 'Tomatoes need sun and water.'));
  });

  group('matching', () {
    test('returns only documents containing every term', () {
      expect(ids(index.search('flutter widgets')), ['1']);
      expect(index.search('flutter tomatoes'), isEmpty);
    });

    test('is case-insensitive and ignores punctuation', () {
      expect(ids(index.search('TOMATOES!')), ['4']);
    });

    test('empty query and unknown terms return nothing', () {
      expect(index.search(''), isEmpty);
      expect(index.search('zzzz'), isEmpty);
    });
  });

  group('ranking', () {
    test('title matches outrank body-only matches', () {
      final hits = index.search('flutter');
      expect(hits.first.noteId, '1');
      expect(hits.first.titleMatched, isTrue);
      expect(ids(hits).toSet(), {'1', '2', '3'});
    });

    test('more occurrences rank higher among body matches', () {
      final order = ids(index.search('flutter'));
      expect(order.indexOf('3'), lessThan(order.indexOf('2')));
    });

    test('exact title beats partial title', () {
      index
        ..upsert(doc('5', 'Dart', 'short'))
        ..upsert(doc('6', 'Dart language tour', 'short'));
      final order = ids(index.search('dart'));
      expect(order.indexOf('5'), lessThan(order.indexOf('6')));
    });

    test('scores are positive and sorted descending', () {
      final hits = index.search('flutter');
      expect(hits.every((h) => h.score > 0), isTrue);
      for (var i = 1; i < hits.length; i++) {
        expect(hits[i - 1].score, greaterThanOrEqualTo(hits[i].score));
      }
    });
  });

  group('prefix search', () {
    test('last term matches as a prefix', () {
      expect(ids(index.search('tomat')), ['4']);
      expect(ids(index.search('Flut')).toSet(), {'1', '2', '3'});
    });

    test('trailing space disables prefix matching', () {
      expect(index.search('tomat '), isEmpty);
    });

    test('exact match outranks prefix-only match', () {
      index.upsert(doc('7', 'Planting', 'tomato tomato'));
      index.upsert(doc('8', 'Planter', 'tomatoes everywhere tomatoes'));
      final order = ids(index.search('tomato'));
      expect(order.indexOf('7'), lessThan(order.indexOf('8')));
    });
  });

  group('index maintenance', () {
    test('upsert replaces old content', () {
      index.upsert(doc('4', 'Gardening', 'Now about roses.'));
      expect(index.search('tomatoes'), isEmpty);
      expect(ids(index.search('roses')), ['4']);
      expect(index.documentCount, 4);
    });

    test('remove drops the document', () {
      index.remove('4');
      expect(index.search('tomatoes'), isEmpty);
      expect(index.documentCount, 3);
    });

    test('clear empties the index', () {
      index.clear();
      expect(index.search('flutter'), isEmpty);
    });
  });

  group('tag filters', () {
    setUp(() {
      index
        ..upsert(doc('a', 'Alpha', 'text', tags: {'project/app'}))
        ..upsert(doc('b', 'Beta', 'text', tags: {'project/web', 'urgent'}))
        ..upsert(doc('c', 'Gamma', 'text', tags: {'life'}));
    });

    test('filter with a query', () {
      expect(ids(index.search('text', tags: {'project'})).toSet(), {'a', 'b'});
      expect(ids(index.search('text', tags: {'project/app'})), ['a']);
    });

    test('multiple tags require all', () {
      expect(ids(index.search('text', tags: {'project', 'urgent'})), ['b']);
    });

    test('tag-only filter lists notes by recency', () {
      index.upsert(doc('b', 'Beta', 'text', tags: {'project/web'}, minute: 9));
      expect(ids(index.search('', tags: {'project'})), ['b', 'a']);
    });

    test('tag filter does not match prefixes of segments', () {
      expect(index.search('text', tags: {'proj'}), isEmpty);
    });
  });

  group('snippets', () {
    test('highlights matched words in the title and body', () {
      final hit = index.search('flutter').first;
      expect(hit.title.text, 'Flutter basics');
      expect(hit.title.highlights.single.start, 0);
      final other = index.search('flutter').firstWhere((h) => h.noteId == '3');
      final s = other.snippet;
      expect(s.highlights, isNotEmpty);
      for (final h in s.highlights) {
        expect(s.text.substring(h.start, h.end).toLowerCase(), 'flutter');
      }
    });

    test('long bodies are cut around the first match with ellipses', () {
      final body = '${'lorem ipsum ' * 40}needle ${'dolor sit ' * 40}';
      index.upsert(doc('9', 'Long', body));
      final hit = index.search('needle').single;
      expect(hit.snippet.text.length, lessThan(220));
      expect(hit.snippet.text.startsWith('…'), isTrue);
      expect(hit.snippet.text.endsWith('…'), isTrue);
      final h = hit.snippet.highlights.single;
      expect(hit.snippet.text.substring(h.start, h.end), 'needle');
    });

    test('title-only match falls back to the start of the body', () {
      index.upsert(doc('t', 'Zebra crossing', 'Nothing relevant here.'));
      final hit = index.search('zebra').single;
      expect(hit.snippet.highlights, isEmpty);
      expect(hit.snippet.text, 'Nothing relevant here.');
    });
  });
}
