import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/graph/force_layout.dart';
import 'package:linked_notes/core/graph/graph_data.dart';

GraphData chain(int n) => GraphData(
  [for (var i = 0; i < n; i++) GraphNode(id: '$i', label: '$i', degree: 2)],
  [for (var i = 0; i < n - 1; i++) GraphEdge('$i', '${i + 1}')],
);

GraphData randomGraph(int n, int edges, int seed) {
  final r = math.Random(seed);
  final seen = <String>{};
  final list = <GraphEdge>[];
  while (list.length < edges) {
    final a = r.nextInt(n);
    final b = r.nextInt(n);
    if (a == b || !seen.add('${math.min(a, b)}-${math.max(a, b)}')) continue;
    list.add(GraphEdge('$a', '$b'));
  }
  return GraphData([
    for (var i = 0; i < n; i++) GraphNode(id: '$i', label: '$i', degree: 1),
  ], list);
}

bool allFinite(ForceLayout l) =>
    l.xs.every((v) => v.isFinite) && l.ys.every((v) => v.isFinite);

double dist(ForceLayout l, int a, int b) =>
    math.sqrt(math.pow(l.xs[a] - l.xs[b], 2) + math.pow(l.ys[a] - l.ys[b], 2));

void main() {
  group('ForceLayout', () {
    test('initial positions are deterministic for a seed', () {
      final a = ForceLayout(chain(10), seed: 3);
      final b = ForceLayout(chain(10), seed: 3);
      final c = ForceLayout(chain(10), seed: 4);
      expect(a.xs, equals(b.xs));
      expect(a.xs, isNot(equals(c.xs)));
    });

    test('empty and single-node graphs are fine', () {
      expect(ForceLayout(GraphData(const [], const [])).run(), greaterThan(0));
      final one = ForceLayout(chain(1))..run();
      expect(allFinite(one), isTrue);
    });

    test('converges: temperature cools and kinetic energy vanishes', () {
      final l = ForceLayout(randomGraph(40, 70, 1));
      final steps = l.run(maxSteps: 2000);
      expect(l.isSettled, isTrue);
      expect(steps, lessThan(2000));
      final energy = l.step();
      expect(energy, lessThan(0.5));
    });

    test('never produces NaN or infinity', () {
      for (final seed in [1, 2, 3]) {
        final l = ForceLayout(randomGraph(60, 120, seed), seed: seed);
        for (var i = 0; i < 400; i++) {
          l.step();
          expect(allFinite(l), isTrue);
        }
      }
    });

    test('connected nodes end up near the spring length', () {
      final l = ForceLayout(chain(6))..run();
      for (var i = 0; i < 5; i++) {
        final d = dist(l, i, i + 1);
        expect(d, greaterThan(l.config.springLength * 0.5));
        expect(d, lessThan(l.config.springLength * 2));
      }
    });

    test('linked pairs are closer on average than unlinked pairs', () {
      final g = randomGraph(30, 40, 9);
      final l = ForceLayout(g)..run();
      final linked = <String>{
        for (final e in g.edges) '${e.source}-${e.target}',
      };
      var lsum = 0.0, lcount = 0, usum = 0.0, ucount = 0;
      for (var i = 0; i < 30; i++) {
        for (var j = i + 1; j < 30; j++) {
          final isLinked = linked.contains('$i-$j') || linked.contains('$j-$i');
          if (isLinked) {
            lsum += dist(l, i, j);
            lcount++;
          } else {
            usum += dist(l, i, j);
            ucount++;
          }
        }
      }
      expect(lsum / lcount, lessThan(usum / ucount));
    });

    test('nodes do not collapse onto each other', () {
      final l = ForceLayout(chain(12))..run();
      var minDist = double.infinity;
      for (var i = 0; i < 12; i++) {
        for (var j = i + 1; j < 12; j++) {
          minDist = math.min(minDist, dist(l, i, j));
        }
      }
      expect(minDist, greaterThan(20));
    });

    test('layout stays centred around the origin', () {
      final l = ForceLayout(randomGraph(25, 30, 5))..run();
      final cx = l.xs.reduce((a, b) => a + b) / 25;
      final cy = l.ys.reduce((a, b) => a + b) / 25;
      expect(cx.abs(), lessThan(150));
      expect(cy.abs(), lessThan(150));
    });

    test('reheat revives a settled layout', () {
      final l = ForceLayout(chain(5))..run();
      expect(l.isSettled, isTrue);
      l.reheat();
      expect(l.isSettled, isFalse);
    });

    test('positions can seed the next layout', () {
      final first = ForceLayout(chain(6))..run();
      final bigger = ForceLayout(chain(7), initialPositions: first.positions);
      for (var i = 0; i < 6; i++) {
        expect(bigger.xs[i], first.xs[i]);
        expect(bigger.ys[i], first.ys[i]);
      }
      // The new node starts near its only neighbour (node 5).
      expect(dist(bigger, 5, 6), lessThan(bigger.config.springLength));
    });

    test('nodes starting at exactly the same point are pushed apart', () {
      final g = chain(4);
      final l = ForceLayout(
        g,
        initialPositions: {for (final n in g.nodes) n.id: (0.0, 0.0)},
      );
      for (var i = 0; i < 50; i++) {
        l.step();
      }
      expect(allFinite(l), isTrue);
      l.reheat(1);
      l.run();
      expect(dist(l, 0, 1), greaterThan(10));
      expect(dist(l, 1, 2), greaterThan(10));
    });

    test('a pinned node stays put while others move around it', () {
      final l = ForceLayout(chain(5));
      l.pin(2, 500, -300);
      final before = dist(l, 1, 2);
      l.run();
      expect(l.xs[2], 500);
      expect(l.ys[2], -300);
      expect(l.isPinned(2), isTrue);
      // Neighbours are pulled towards the pinned node.
      expect(dist(l, 1, 2), lessThan(before));
      l.unpin(2);
      l.reheat(1);
      l.run();
      expect(l.isPinned(2), isFalse);
      expect(allFinite(l), isTrue);
    });

    test('indexOf maps ids to node indices', () {
      final l = ForceLayout(chain(4));
      expect(l.indexOf('2'), 2);
      expect(l.indexOf('nope'), isNull);
    });
  });
}
