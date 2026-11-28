import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/search/fuzzy.dart';

void main() {
  group('fuzzyMatch', () {
    test('matches subsequences and reports positions', () {
      final m = fuzzyMatch('fbs', 'Flutter basics')!;
      expect(m.positions.length, 3);
      expect(m.positions.first, 0);
    });

    test('returns null when not a subsequence', () {
      expect(fuzzyMatch('xyz', 'Flutter basics'), isNull);
      expect(fuzzyMatch('abc', 'ab'), isNull);
      expect(fuzzyMatch('ba', 'ab'), isNull);
    });

    test('empty query matches everything with zero score', () {
      final m = fuzzyMatch('  ', 'anything')!;
      expect(m.score, 0);
      expect(m.positions, isEmpty);
    });

    test('is case-insensitive and ignores spaces in the query', () {
      expect(fuzzyMatch('MY note', 'my_note'), isNotNull);
    });

    test('prefers consecutive runs over scattered characters', () {
      final tight = fuzzyMatch('note', 'a note b')!;
      final loose = fuzzyMatch('note', 'n-o-t-e')!;
      expect(tight.score, greaterThan(loose.score));
    });

    test('prefers word-start matches', () {
      final boundary = fuzzyMatch('gt', 'Graph Theory')!;
      final inner = fuzzyMatch('gt', 'Bigot')!;
      expect(boundary.score, greaterThan(inner.score));
      expect(boundary.positions, [0, 6]);
    });

    test('finds the best alignment, not just the first greedy one', () {
      // Greedy would pick the 'a' in "xaxa"; the best is the "ab" run.
      final m = fuzzyMatch('ab', 'xaxab')!;
      expect(m.positions, [3, 4]);
    });

    test('camelCase boundaries earn a bonus', () {
      final m = fuzzyMatch('ln', 'LinkedNotes')!;
      expect(m.positions, [0, 6]);
    });
  });

  group('fuzzyRank', () {
    final titles = ['Project plan', 'Plan B', 'Daily planner', 'Groceries'];

    test('filters and orders by score', () {
      final r = fuzzyRank('plan', titles, (t) => t);
      expect(r.map((e) => e.item).first, 'Plan B');
      expect(r.map((e) => e.item), isNot(contains('Groceries')));
      expect(r, hasLength(3));
    });

    test('empty query keeps original order', () {
      final r = fuzzyRank('', titles, (t) => t);
      expect(r.map((e) => e.item), titles);
    });

    test('limit truncates', () {
      expect(fuzzyRank('p', titles, (t) => t, limit: 2), hasLength(2));
    });
  });
}
