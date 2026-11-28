import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:linked_notes/core/graph/force_layout.dart';
import 'package:linked_notes/core/graph/graph_data.dart';
import 'package:linked_notes/ui/graph/graph_painter.dart';

/// Shows a [GraphData] and animates a [ForceLayout] until it settles.
class GraphView extends StatefulWidget {
  const GraphView({
    required this.graph,
    required this.onNodeTap,
    super.key,
    this.centerId,
  });

  final GraphData graph;

  /// Note at the heart of a local graph. It is held at the origin and
  /// drawn highlighted together with its neighbours.
  final String? centerId;

  final void Function(String noteId) onNodeTap;

  @override
  State<GraphView> createState() => _GraphViewState();
}

class _GraphViewState extends State<GraphView>
    with SingleTickerProviderStateMixin {
  late ForceLayout _layout;
  late final Ticker _ticker;
  final ValueNotifier<int> _frame = ValueNotifier<int>(0);
  Map<String, TextPainter> _labels = <String, TextPainter>{};
  double _scale = 1;
  Offset _offset = Offset.zero;

  @override
  void initState() {
    super.initState();
    _buildLayout(null);
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _rebuildLabels();
  }

  @override
  void didUpdateWidget(GraphView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(oldWidget.graph, widget.graph) &&
        oldWidget.centerId == widget.centerId) {
      return;
    }
    if (_signature(oldWidget.graph) != _signature(widget.graph) ||
        oldWidget.centerId != widget.centerId) {
      _buildLayout(_layout.positions);
    }
    _rebuildLabels();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    for (final painter in _labels.values) {
      painter.dispose();
    }
    super.dispose();
  }

  static String _signature(GraphData g) =>
      '${g.nodes.map((n) => n.id).join(',')}|'
      '${g.edges.map((e) => '${e.source}>${e.target}').join(',')}';

  void _buildLayout(Map<String, (double, double)>? previous) {
    _layout = ForceLayout(widget.graph, initialPositions: previous);
    final centerIndex = widget.centerId == null
        ? null
        : _layout.indexOf(widget.centerId!);
    if (centerIndex != null) _layout.pin(centerIndex, 0, 0);
    if (previous == null) {
      // Pre-simulate so the first frame is already close to a good layout.
      final steps = widget.graph.nodes.length <= 250 ? 150 : 40;
      for (var i = 0; i < steps; i++) {
        _layout.step();
      }
    } else {
      _layout.reheat(0.6);
    }
    if (mounted) _wake();
  }

  void _rebuildLabels() {
    for (final painter in _labels.values) {
      painter.dispose();
    }
    final color = Theme.of(context).colorScheme.onSurface;
    _labels = <String, TextPainter>{
      for (final node in widget.graph.nodes)
        node.id: TextPainter(
          text: TextSpan(
            text: node.label,
            style: TextStyle(fontSize: 11, color: color),
          ),
          textDirection: TextDirection.ltr,
          maxLines: 1,
          ellipsis: '…',
        )..layout(maxWidth: 140),
    };
  }

  void _wake() => _ticker.muted = false;

  void _onTick(Duration elapsed) {
    if (_layout.isSettled) {
      _ticker.muted = true;
      return;
    }
    _layout.step();
    _frame.value++;
  }

  GraphPalette _palette(ColorScheme scheme) => GraphPalette(
    edge: scheme.outlineVariant,
    edgeHighlight: scheme.primary.withAlpha(180),
    node: scheme.secondary,
    orphan: scheme.outline,
    center: scheme.primary,
    neighbour: scheme.tertiary,
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final centerId = widget.centerId;
    return CustomPaint(
      size: Size.infinite,
      painter: GraphPainter(
        layout: _layout,
        labels: _labels,
        scale: _scale,
        offset: _offset,
        palette: _palette(scheme),
        repaint: _frame,
        centerId: centerId,
        neighbourIds: centerId == null
            ? const <String>{}
            : widget.graph.neighboursOf(centerId),
      ),
    );
  }
}
