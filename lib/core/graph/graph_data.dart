import 'package:linked_notes/core/links/link_index.dart';
import 'package:linked_notes/core/models/note.dart';

/// A note as a vertex of the graph.
class GraphNode {
  const GraphNode({
    required this.id,
    required this.label,
    required this.degree,
  });

  final String id;
  final String label;

  /// Number of distinct notes this note is linked with (either direction).
  final int degree;
}

/// A link between two notes. Mutual links are represented by one edge.
class GraphEdge {
  const GraphEdge(this.source, this.target);

  final String source;
  final String target;
}

/// Notes (nodes) and the links between them (edges).
class GraphData {
  GraphData(this.nodes, this.edges);

  /// Builds the graph of all [notes] using resolved links from [index].
  factory GraphData.fromNotes(Iterable<Note> notes, LinkIndex index) {
    final list = notes.toList();
    final neighbours = <String, Set<String>>{
      for (final n in list) n.id: <String>{},
    };
    final edges = <GraphEdge>[];
    final seen = <String>{};
    for (final n in list) {
      for (final target in index.outgoing(n.id)) {
        if (!neighbours.containsKey(target)) continue;
        neighbours[n.id]!.add(target);
        neighbours[target]!.add(n.id);
        final key = n.id.compareTo(target) < 0
            ? '${n.id}\u0000$target'
            : '$target\u0000${n.id}';
        if (seen.add(key)) edges.add(GraphEdge(n.id, target));
      }
    }
    return GraphData(<GraphNode>[
      for (final n in list)
        GraphNode(id: n.id, label: n.title, degree: neighbours[n.id]!.length),
    ], edges);
  }

  final List<GraphNode> nodes;
  final List<GraphEdge> edges;

  bool contains(String id) => nodes.any((n) => n.id == id);

  /// Ids adjacent to [id], ignoring edge direction.
  Set<String> neighboursOf(String id) => <String>{
    for (final e in edges)
      if (e.source == id) e.target else if (e.target == id) e.source,
  };

  /// The sub-graph within [hops] links of [centerId] (breadth-first,
  /// ignoring edge direction). Node degrees keep their full-graph values so
  /// node sizes stay comparable. Returns an empty graph for unknown ids.
  GraphData localSubgraph(String centerId, int hops) {
    if (!contains(centerId) || hops < 0) return GraphData(const [], const []);
    final adjacency = <String, Set<String>>{};
    for (final e in edges) {
      adjacency.putIfAbsent(e.source, () => <String>{}).add(e.target);
      adjacency.putIfAbsent(e.target, () => <String>{}).add(e.source);
    }
    final depth = <String, int>{centerId: 0};
    final queue = <String>[centerId];
    for (var head = 0; head < queue.length; head++) {
      final current = queue[head];
      final d = depth[current]!;
      if (d >= hops) continue;
      for (final next in adjacency[current] ?? const <String>{}) {
        if (depth.containsKey(next)) continue;
        depth[next] = d + 1;
        queue.add(next);
      }
    }
    return GraphData(
      <GraphNode>[
        for (final n in nodes)
          if (depth.containsKey(n.id)) n,
      ],
      <GraphEdge>[
        for (final e in edges)
          if (depth.containsKey(e.source) && depth.containsKey(e.target)) e,
      ],
    );
  }
}
