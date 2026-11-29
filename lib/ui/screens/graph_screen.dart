import 'package:linked_notes/core/graph/graph_data.dart';
import 'package:linked_notes/ui/app_scope.dart';
import 'package:linked_notes/ui/graph/graph_view.dart';
import 'package:linked_notes/ui/navigation.dart';
import 'package:material_ui/material_ui.dart';

/// The graph of all notes, or a local graph of N hops around [centerId].
class GraphScreen extends StatefulWidget {
  const GraphScreen({super.key, this.centerId});

  /// When set, the local graph around this note is available (and shown
  /// first).
  final String? centerId;

  @override
  State<GraphScreen> createState() => _GraphScreenState();
}

class _GraphScreenState extends State<GraphScreen> {
  late bool _local = widget.centerId != null;
  int _hops = 2;

  GraphData? _source;
  GraphData? _cached;
  int? _cachedHops;

  /// Memoised so the graph view is not rebuilt on every frame.
  GraphData _localGraph(GraphData full, String centerId) {
    if (_cached != null && identical(_source, full) && _cachedHops == _hops) {
      return _cached!;
    }
    _source = full;
    _cachedHops = _hops;
    return _cached = full.localSubgraph(centerId, _hops);
  }

  @override
  Widget build(BuildContext context) {
    final controller = NotesScope.of(context);
    final full = controller.graph;
    final centerId = widget.centerId;
    final showLocal = _local && centerId != null;
    final graph = showLocal ? _localGraph(full, centerId) : full;

    return Scaffold(
      appBar: AppBar(title: Text(showLocal ? 'Local graph' : 'Graph')),
      body: Column(
        children: <Widget>[
          Expanded(
            child: graph.nodes.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Nothing to show yet. Create notes and link them with [[wikilinks]].',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : GraphView(
                    key: ValueKey<String>('$showLocal-$_hops'),
                    graph: graph,
                    centerId: showLocal ? centerId : null,
                    onNodeTap: (id) => openNote(context, id),
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: <Widget>[
                  SegmentedButton<bool>(
                    segments: <ButtonSegment<bool>>[
                      const ButtonSegment<bool>(
                        value: false,
                        label: Text('Global'),
                        icon: Icon(Icons.public),
                      ),
                      ButtonSegment<bool>(
                        value: true,
                        label: const Text('Local'),
                        icon: const Icon(Icons.hub_outlined),
                        enabled: centerId != null,
                      ),
                    ],
                    selected: <bool>{showLocal},
                    onSelectionChanged: (selection) =>
                        setState(() => _local = selection.first),
                  ),
                  if (showLocal) ...<Widget>[
                    const SizedBox(width: 16),
                    Text('Depth $_hops'),
                    Expanded(
                      child: Slider(
                        value: _hops.toDouble(),
                        min: 1,
                        max: 4,
                        divisions: 3,
                        label: '$_hops',
                        onChanged: (v) => setState(() => _hops = v.round()),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
