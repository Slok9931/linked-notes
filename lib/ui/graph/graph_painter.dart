import 'dart:math' as math;

import 'package:linked_notes/core/graph/force_layout.dart';
import 'package:material_ui/material_ui.dart';

/// Colours used to draw the graph.
class GraphPalette {
  const GraphPalette({
    required this.edge,
    required this.edgeHighlight,
    required this.node,
    required this.orphan,
    required this.center,
    required this.neighbour,
  });

  final Color edge;
  final Color edgeHighlight;
  final Color node;
  final Color orphan;
  final Color center;
  final Color neighbour;
}

/// Node radius grows with the number of links, within sensible limits.
double nodeRadius(int degree) =>
    math.min(24, 5 + 3 * math.sqrt(degree.toDouble()));

/// Draws a [ForceLayout]: edges, nodes sized by link count and labels.
///
/// The painter repaints whenever [repaint] fires, which the view drives
/// from its ticker, so the simulation never triggers widget rebuilds.
class GraphPainter extends CustomPainter {
  GraphPainter({
    required this.layout,
    required this.labels,
    required this.scale,
    required this.offset,
    required this.palette,
    required Listenable repaint,
    this.centerId,
    this.neighbourIds = const <String>{},
  }) : super(repaint: repaint);

  final ForceLayout layout;
  final Map<String, TextPainter> labels;
  final double scale;
  final Offset offset;
  final GraphPalette palette;
  final String? centerId;
  final Set<String> neighbourIds;

  @override
  void paint(Canvas canvas, Size size) {
    final graph = layout.graph;
    canvas
      ..save()
      ..translate(size.width / 2 + offset.dx, size.height / 2 + offset.dy)
      ..scale(scale);

    final stroke = 1.2 / scale.clamp(0.6, 2.0);
    final edgePaint = Paint()
      ..color = palette.edge
      ..strokeWidth = stroke
      ..style = PaintingStyle.stroke;
    final highlightPaint = Paint()
      ..color = palette.edgeHighlight
      ..strokeWidth = stroke * 1.6
      ..style = PaintingStyle.stroke;

    for (final edge in graph.edges) {
      final a = layout.indexOf(edge.source);
      final b = layout.indexOf(edge.target);
      if (a == null || b == null) continue;
      final touchesCenter = edge.source == centerId || edge.target == centerId;
      canvas.drawLine(
        Offset(layout.xs[a], layout.ys[a]),
        Offset(layout.xs[b], layout.ys[b]),
        touchesCenter ? highlightPaint : edgePaint,
      );
    }

    final nodePaint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < graph.nodes.length; i++) {
      final node = graph.nodes[i];
      final isCenter = node.id == centerId;
      nodePaint.color = isCenter
          ? palette.center
          : neighbourIds.contains(node.id)
          ? palette.neighbour
          : node.degree == 0
          ? palette.orphan
          : palette.node;
      final radius = nodeRadius(node.degree) * (isCenter ? 1.25 : 1);
      final position = Offset(layout.xs[i], layout.ys[i]);
      canvas.drawCircle(position, radius, nodePaint);

      final label = labels[node.id];
      if (label != null && (scale >= 0.55 || isCenter)) {
        label.paint(
          canvas,
          Offset(position.dx - label.width / 2, position.dy + radius + 2),
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(GraphPainter oldDelegate) =>
      oldDelegate.scale != scale ||
      oldDelegate.offset != offset ||
      oldDelegate.layout != layout ||
      oldDelegate.labels != labels ||
      oldDelegate.centerId != centerId ||
      oldDelegate.neighbourIds != neighbourIds ||
      oldDelegate.palette != palette;
}
