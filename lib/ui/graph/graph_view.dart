import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:linked_notes/core/graph/force_layout.dart';
import 'package:linked_notes/core/graph/graph_data.dart';
import 'package:linked_notes/ui/graph/graph_painter.dart';
import 'package:material_ui/material_ui.dart';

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
  Size _size = Size.zero;

  // Gesture state.
  int? _dragIndex;
  double _startScale = 1;
  Offset _startOffset = Offset.zero;
  Offset _startFocal = Offset.zero;

  @override
  void initState() {
    super.initState();
    // The ticker must exist before the first layout wakes it up.
    _ticker = createTicker(_onTick)..start();
    _buildLayout(null);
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

  Offset get _center => Offset(_size.width / 2, _size.height / 2);

  Offset _toWorld(Offset screen) => (screen - _center - _offset) / _scale;

  /// The node under a screen position, or null.
  int? _nodeAt(Offset screen) {
    final world = _toWorld(screen);
    final nodes = widget.graph.nodes;
    for (var i = nodes.length - 1; i >= 0; i--) {
      final reach = nodeRadius(nodes[i].degree) + 8 / _scale;
      final dx = _layout.xs[i] - world.dx;
      final dy = _layout.ys[i] - world.dy;
      if (dx * dx + dy * dy <= reach * reach) return i;
    }
    return null;
  }

  /// Zooms to [newScale] keeping the world point under [focal] fixed.
  void _zoomAt(Offset focal, double newScale) {
    final world = _toWorld(focal);
    final clamped = newScale.clamp(0.2, 4.0);
    setState(() {
      _scale = clamped;
      _offset = focal - _center - world * clamped;
    });
  }

  void _fit() {
    if (widget.graph.nodes.isEmpty) return;
    var minX = double.infinity, minY = double.infinity;
    var maxX = -double.infinity, maxY = -double.infinity;
    for (var i = 0; i < _layout.nodeCount; i++) {
      minX = math.min(minX, _layout.xs[i]);
      maxX = math.max(maxX, _layout.xs[i]);
      minY = math.min(minY, _layout.ys[i]);
      maxY = math.max(maxY, _layout.ys[i]);
    }
    final width = math.max(1.0, maxX - minX) + 160;
    final height = math.max(1.0, maxY - minY) + 160;
    final scale = math.min(_size.width / width, _size.height / height);
    final mid = Offset((minX + maxX) / 2, (minY + maxY) / 2);
    setState(() {
      _scale = scale.clamp(0.2, 2.0);
      _offset = -mid * _scale;
    });
  }

  void _onScaleStart(ScaleStartDetails details) {
    _startScale = _scale;
    _startOffset = _offset;
    _startFocal = details.localFocalPoint;
    _dragIndex = details.pointerCount == 1
        ? _nodeAt(details.localFocalPoint)
        : null;
    if (_dragIndex != null) {
      _layout.reheat(0.3);
      _wake();
    }
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final drag = _dragIndex;
    if (drag != null) {
      final world = _toWorld(details.localFocalPoint);
      _layout
        ..pin(drag, world.dx, world.dy)
        ..reheat(0.3);
      _wake();
      return;
    }
    final newScale = (_startScale * details.scale).clamp(0.2, 4.0);
    final worldAtStart = (_startFocal - _center - _startOffset) / _startScale;
    setState(() {
      _scale = newScale;
      _offset = details.localFocalPoint - _center - worldAtStart * newScale;
    });
  }

  void _onScaleEnd(ScaleEndDetails details) {
    final drag = _dragIndex;
    _dragIndex = null;
    if (drag == null) return;
    // The centre of a local graph stays where the reader dropped it.
    if (widget.graph.nodes[drag].id != widget.centerId) _layout.unpin(drag);
    _layout.reheat(0.3);
    _wake();
  }

  void _onTapUp(TapUpDetails details) {
    final index = _nodeAt(details.localPosition);
    if (index != null) widget.onNodeTap(widget.graph.nodes[index].id);
  }

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is PointerScrollEvent) {
      _zoomAt(
        event.localPosition,
        _scale * math.exp(-event.scrollDelta.dy / 300),
      );
    }
  }

  Widget _zoomButtons() {
    Widget button(IconData icon, String tooltip, VoidCallback onPressed) {
      return IconButton.filledTonal(
        icon: Icon(icon),
        tooltip: tooltip,
        onPressed: onPressed,
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        button(Icons.add, 'Zoom in', () => _zoomAt(_center, _scale * 1.3)),
        button(Icons.remove, 'Zoom out', () => _zoomAt(_center, _scale / 1.3)),
        button(Icons.fit_screen, 'Fit to screen', _fit),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final centerId = widget.centerId;
    return LayoutBuilder(
      builder: (context, constraints) {
        _size = constraints.biggest;
        return Stack(
          children: <Widget>[
            Positioned.fill(
              child: Listener(
                onPointerSignal: _onPointerSignal,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: _onTapUp,
                  onScaleStart: _onScaleStart,
                  onScaleUpdate: _onScaleUpdate,
                  onScaleEnd: _onScaleEnd,
                  child: ClipRect(
                    child: CustomPaint(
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
                    ),
                  ),
                ),
              ),
            ),
            Positioned(right: 12, bottom: 12, child: _zoomButtons()),
          ],
        );
      },
    );
  }
}
