import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/graph/graph_data.dart';
import 'package:linked_notes/core/links/link_index.dart';
import 'package:linked_notes/core/models/note.dart';

Note note(String id, String body) => Note(
  id: id,
  title: id.toUpperCase(),
  body: body,
  createdAt: DateTime.utc(2025),
  updatedAt: DateTime.utc(2025),
);

GraphData build(List<Note> notes) =>
    GraphData.fromNotes(notes, LinkIndex.build(notes));

void main() {
  // a -> b -> c -> d, a <-> e, f isolated
  final notes = [
    note('a', '[[B]] [[E]]'),
    note('b', '[[C]]'),
    note('c', '[[D]]'),
    note('d', ''),
    note('e', '[[A]]'),
    note('f', 'alone [[Ghost]]'),
  ];
  final graph = build(notes);

  group('GraphData.fromNotes', () {
    test('creates one node per note and one edge per linked pair', () {
      expect(graph.nodes, hasLength(6));
      // a-b, a-e (mutual -> one edge), b-c, c-d
      expect(graph.edges, hasLength(4));
    });

    test('degree counts distinct neighbours in both directions', () {
      int degree(String id) => graph.nodes.firstWhere((n) => n.id == id).degree;
      expect(degree('a'), 2);
      expect(degree('b'), 2);
      expect(degree('d'), 1);
      expect(degree('f'), 0);
    });

    test('unresolved links create no edges', () {
      expect(graph.neighboursOf('f'), isEmpty);
    });
  });

  group('localSubgraph', () {
    List<String> ids(GraphData g) => g.nodes.map((n) => n.id).toList()..sort();

    test('0 hops is only the centre', () {
      expect(ids(graph.localSubgraph('a', 0)), ['a']);
    });

    test('1 hop includes direct neighbours in both directions', () {
      expect(ids(graph.localSubgraph('b', 1)), ['a', 'b', 'c']);
    });

    test('2 hops expands further and keeps induced edges only', () {
      final g = graph.localSubgraph('a', 2);
      expect(ids(g), ['a', 'b', 'c', 'e']);
      expect(g.edges, hasLength(3));
    });

    test('keeps full-graph degrees', () {
      final g = graph.localSubgraph('d', 1);
      expect(g.nodes.firstWhere((n) => n.id == 'c').degree, 2);
    });

    test('unknown centre yields an empty graph', () {
      expect(graph.localSubgraph('zzz', 2).nodes, isEmpty);
    });
  });
}
