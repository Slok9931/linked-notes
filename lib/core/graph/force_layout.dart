import 'dart:math' as math;

import 'package:linked_notes/core/graph/graph_data.dart';

/// Tunable constants of the simulation.
class ForceLayoutConfig {
  const ForceLayoutConfig({
    this.repulsion = 3000,
    this.springLength = 90,
    this.springStiffness = 0.06,
    this.gravity = 0.015,
    this.damping = 0.82,
    this.maxVelocity = 30,
  });

  /// Strength of the inverse-square push between every pair of nodes.
  final double repulsion;

  /// Rest length of an edge.
  final double springLength;

  /// Hooke constant of edges.
  final double springStiffness;

  /// Pull towards the origin that keeps disconnected parts together.
  final double gravity;

  /// Fraction of velocity kept each step (0..1).
  final double damping;

  /// Per-step speed limit, which keeps the simulation numerically stable.
  final double maxVelocity;
}

/// A force-directed layout (Fruchterman-Reingold / spring-embedder style).
///
/// Every pair of nodes repels, edges act as springs, a weak gravity keeps
/// everything centred and velocities are damped. Pure Dart: the UI reads
/// [xs]/[ys] and calls [step] from a ticker.
class ForceLayout {
  ForceLayout(
    this.graph, {
    this.config = const ForceLayoutConfig(),
    int seed = 42,
  }) : xs = List<double>.filled(graph.nodes.length, 0),
       ys = List<double>.filled(graph.nodes.length, 0),
       _vx = List<double>.filled(graph.nodes.length, 0),
       _vy = List<double>.filled(graph.nodes.length, 0),
       _fx = List<double>.filled(graph.nodes.length, 0),
       _fy = List<double>.filled(graph.nodes.length, 0) {
    _initialisePositions(seed);
  }

  final GraphData graph;
  final ForceLayoutConfig config;

  /// Current node positions, indexed like `graph.nodes`.
  final List<double> xs;
  final List<double> ys;

  final List<double> _vx;
  final List<double> _vy;
  final List<double> _fx;
  final List<double> _fy;
  late final List<int> _edgeSources;
  late final List<int> _edgeTargets;

  int get nodeCount => graph.nodes.length;

  /// Spreads nodes on a deterministic sunflower spiral with a little jitter.
  void _initialisePositions(int seed) {
    final random = math.Random(seed);
    const golden = 2.399963229728653;
    for (var i = 0; i < nodeCount; i++) {
      final r = config.springLength * 0.7 * math.sqrt(i + 0.5);
      final a = i * golden;
      xs[i] = r * math.cos(a) + (random.nextDouble() - 0.5) * 4;
      ys[i] = r * math.sin(a) + (random.nextDouble() - 0.5) * 4;
    }
  }

  /// Advances the simulation one step and returns the kinetic energy.
  double step() {
    final n = nodeCount;
    for (var i = 0; i < n; i++) {
      _fx[i] = 0;
      _fy[i] = 0;
    }
    _applyRepulsion();
    _applySprings();
    _applyGravity();
    return _integrate();
  }

  void _applyRepulsion() {
    final n = nodeCount;
    for (var i = 0; i < n; i++) {
      for (var j = i + 1; j < n; j++) {
        final dx = xs[i] - xs[j];
        final dy = ys[i] - ys[j];
        var d2 = dx * dx + dy * dy;
        if (d2 < 1) d2 = 1;
        final dist = math.sqrt(d2);
        final f = config.repulsion / d2;
        final fx = f * dx / dist;
        final fy = f * dy / dist;
        _fx[i] += fx;
        _fy[i] += fy;
        _fx[j] -= fx;
        _fy[j] -= fy;
      }
    }
  }

  void _applySprings() {
    for (var k = 0; k < _edgeSources.length; k++) {
      final s = _edgeSources[k];
      final t = _edgeTargets[k];
      final dx = xs[t] - xs[s];
      final dy = ys[t] - ys[s];
      final dist = math.max(1.0, math.sqrt(dx * dx + dy * dy));
      final f = config.springStiffness * (dist - config.springLength);
      final fx = f * dx / dist;
      final fy = f * dy / dist;
      _fx[s] += fx;
      _fy[s] += fy;
      _fx[t] -= fx;
      _fy[t] -= fy;
    }
  }

  void _applyGravity() {
    for (var i = 0; i < nodeCount; i++) {
      _fx[i] -= config.gravity * xs[i];
      _fy[i] -= config.gravity * ys[i];
    }
  }

  double _integrate() {
    var energy = 0.0;
    for (var i = 0; i < nodeCount; i++) {
      var vx = (_vx[i] + _fx[i]) * config.damping;
      var vy = (_vy[i] + _fy[i]) * config.damping;
      final speed = math.sqrt(vx * vx + vy * vy);
      if (speed > config.maxVelocity) {
        vx *= config.maxVelocity / speed;
        vy *= config.maxVelocity / speed;
      }
      _vx[i] = vx;
      _vy[i] = vy;
      xs[i] += vx;
      ys[i] += vy;
      energy += 0.5 * (vx * vx + vy * vy);
    }
    return energy;
  }
}
