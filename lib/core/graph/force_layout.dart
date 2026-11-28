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
    this.alphaDecay = 0.02,
    this.alphaMin = 0.01,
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

  /// Fraction of the remaining "temperature" lost per step. Forces are
  /// scaled by it, so the layout always cools down and settles.
  final double alphaDecay;

  /// The layout counts as settled once the temperature falls below this.
  final double alphaMin;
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
    Map<String, (double, double)>? initialPositions,
  }) : xs = List<double>.filled(graph.nodes.length, 0),
       ys = List<double>.filled(graph.nodes.length, 0),
       _vx = List<double>.filled(graph.nodes.length, 0),
       _vy = List<double>.filled(graph.nodes.length, 0),
       _fx = List<double>.filled(graph.nodes.length, 0),
       _fy = List<double>.filled(graph.nodes.length, 0) {
    final index = <String, int>{
      for (var i = 0; i < graph.nodes.length; i++) graph.nodes[i].id: i,
    };
    _edgeSources = <int>[];
    _edgeTargets = <int>[];
    for (final e in graph.edges) {
      final s = index[e.source];
      final t = index[e.target];
      if (s == null || t == null || s == t) continue;
      _edgeSources.add(s);
      _edgeTargets.add(t);
    }
    _initialisePositions(seed, initialPositions ?? const {});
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
  final Set<int> _pinned = <int>{};
  late final List<int> _edgeSources;
  late final List<int> _edgeTargets;

  /// Simulation temperature: 1 when hot, towards 0 as the layout settles.
  double alpha = 1;

  int get nodeCount => graph.nodes.length;

  /// True once the layout has cooled down; further steps barely move nodes.
  bool get isSettled => alpha < config.alphaMin;

  /// Holds node [i] at ([x], [y]) while it is dragged. Other nodes keep
  /// reacting to it. Call [unpin] to release it.
  void pin(int i, double x, double y) {
    _pinned.add(i);
    xs[i] = x;
    ys[i] = y;
    _vx[i] = 0;
    _vy[i] = 0;
  }

  void unpin(int i) => _pinned.remove(i);

  bool isPinned(int i) => _pinned.contains(i);

  /// Makes the layout lively again (after a drag or when data changes).
  void reheat([double to = 0.5]) {
    if (alpha < to) alpha = to;
  }

  /// Spreads nodes on a deterministic sunflower spiral with a little jitter.
  ///
  /// Nodes present in [initial] keep their old position; new nodes that are
  /// linked to positioned ones start near them, so the graph does not jump
  /// when notes are added.
  void _initialisePositions(int seed, Map<String, (double, double)> initial) {
    final random = math.Random(seed);
    const golden = 2.399963229728653;
    final placed = List<bool>.filled(nodeCount, false);
    for (var i = 0; i < nodeCount; i++) {
      final known = initial[graph.nodes[i].id];
      if (known != null) {
        xs[i] = known.$1;
        ys[i] = known.$2;
        placed[i] = true;
        continue;
      }
      final r = config.springLength * 0.7 * math.sqrt(i + 0.5);
      final a = i * golden;
      xs[i] = r * math.cos(a) + (random.nextDouble() - 0.5) * 4;
      ys[i] = r * math.sin(a) + (random.nextDouble() - 0.5) * 4;
    }
    if (initial.isEmpty) return;
    for (var k = 0; k < _edgeSources.length; k++) {
      final s = _edgeSources[k];
      final t = _edgeTargets[k];
      if (placed[s] == placed[t]) continue;
      final fixed = placed[s] ? s : t;
      final moved = placed[s] ? t : s;
      final spread = config.springLength * 0.5;
      xs[moved] = xs[fixed] + (random.nextDouble() - 0.5) * spread;
      ys[moved] = ys[fixed] + (random.nextDouble() - 0.5) * spread;
    }
  }

  Map<String, int>? _indexById;

  /// Index of the node with [id] in [xs]/[ys], or null if absent.
  int? indexOf(String id) {
    final map = _indexById ??= <String, int>{
      for (var i = 0; i < nodeCount; i++) graph.nodes[i].id: i,
    };
    return map[id];
  }

  /// Current positions keyed by note id, e.g. to seed the next layout.
  Map<String, (double, double)> get positions => <String, (double, double)>{
    for (var i = 0; i < nodeCount; i++) graph.nodes[i].id: (xs[i], ys[i]),
  };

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
    final energy = _integrate();
    alpha -= alpha * config.alphaDecay;
    return energy;
  }

  void _applyRepulsion() {
    final n = nodeCount;
    for (var i = 0; i < n; i++) {
      for (var j = i + 1; j < n; j++) {
        var dx = xs[i] - xs[j];
        var dy = ys[i] - ys[j];
        var d2 = dx * dx + dy * dy;
        if (d2 == 0) {
          // Exactly coincident: push apart along a deterministic direction
          // so the pair can never get stuck on top of each other.
          final angle = (i * 31 + j * 17) * 0.7;
          dx = math.cos(angle);
          dy = math.sin(angle);
          d2 = 1;
        } else if (d2 < 1) {
          d2 = 1;
        }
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
      if (_pinned.contains(i)) continue;
      var vx = (_vx[i] + _fx[i] * alpha) * config.damping;
      var vy = (_vy[i] + _fy[i] * alpha) * config.damping;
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

  /// Steps until the layout settles or [maxSteps] is reached; returns the
  /// number of steps taken. Handy for tests and for pre-computing a layout.
  int run({int maxSteps = 1000}) {
    var steps = 0;
    while (steps < maxSteps && !isSettled) {
      step();
      steps++;
    }
    return steps;
  }
}
