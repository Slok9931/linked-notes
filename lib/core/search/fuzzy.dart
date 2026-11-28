/// Result of fuzzy-matching a query against one candidate string.
class FuzzyMatch {
  const FuzzyMatch(this.score, this.positions);

  /// Higher is better.
  final double score;

  /// Indices in the candidate of each matched query character.
  final List<int> positions;
}

const double _matchScore = 10;
const double _consecutiveBonus = 6;
const double _boundaryBonus = 8;
const double _camelBonus = 5;
const double _gapPenalty = 1;
const double _leadingGapPenalty = 0.5;
const double _negInf = -1e12;

bool _isAlnum(int c) =>
    (c >= 0x30 && c <= 0x39) ||
    (c >= 0x41 && c <= 0x5A) ||
    (c >= 0x61 && c <= 0x7A) ||
    c > 0x7F;

bool _isUpper(int c) => c >= 0x41 && c <= 0x5A;

double _positionBonus(String candidate, int j) {
  if (j == 0) return _boundaryBonus;
  final prev = candidate.codeUnitAt(j - 1);
  final cur = candidate.codeUnitAt(j);
  if (!_isAlnum(prev)) return _boundaryBonus;
  if (_isUpper(cur) && !_isUpper(prev)) return _camelBonus;
  return 0;
}

/// Case-insensitive subsequence match that prefers consecutive runs and
/// word starts, like the quick switchers in code editors.
///
/// Whitespace in [query] is ignored. Returns null when [query] is not a
/// subsequence of [candidate]. An empty query matches everything.
FuzzyMatch? fuzzyMatch(String query, String candidate) {
  final q = query.toLowerCase().replaceAll(RegExp(r'\s+'), '');
  if (q.isEmpty) return const FuzzyMatch(0, <int>[]);
  final c = candidate.toLowerCase();
  final n = q.length;
  final m = c.length;
  if (n > m) return null;

  // score[i][j]: best score with query[i] matched at candidate[j].
  final score = List<List<double>>.generate(
    n,
    (_) => List<double>.filled(m, _negInf),
  );
  final from = List<List<int>>.generate(n, (_) => List<int>.filled(m, -1));

  for (var j = 0; j < m; j++) {
    if (c[j] == q[0]) {
      score[0][j] =
          _matchScore + _positionBonus(candidate, j) - j * _leadingGapPenalty;
    }
  }

  for (var i = 1; i < n; i++) {
    // Running best of score[i-1][k] + gap*k over k <= j-2 lets us apply a
    // linear gap penalty in O(1) per cell.
    var runBest = _negInf;
    var runArg = -1;
    for (var j = 1; j < m; j++) {
      final k = j - 2;
      if (k >= 0 && score[i - 1][k] > _negInf) {
        final v = score[i - 1][k] + _gapPenalty * k;
        if (v > runBest) {
          runBest = v;
          runArg = k;
        }
      }
      if (c[j] != q[i]) continue;
      var best = _negInf;
      var arg = -1;
      if (score[i - 1][j - 1] > _negInf) {
        best = score[i - 1][j - 1] + _consecutiveBonus;
        arg = j - 1;
      }
      if (runArg != -1) {
        final gapped = runBest - _gapPenalty * (j - 1);
        if (gapped > best) {
          best = gapped;
          arg = runArg;
        }
      }
      if (arg == -1) continue;
      score[i][j] = best + _matchScore + _positionBonus(candidate, j);
      from[i][j] = arg;
    }
  }

  var endJ = -1;
  var best = _negInf;
  for (var j = 0; j < m; j++) {
    if (score[n - 1][j] > best) {
      best = score[n - 1][j];
      endJ = j;
    }
  }
  if (endJ == -1) return null;

  final positions = List<int>.filled(n, 0);
  var j = endJ;
  for (var i = n - 1; i >= 0; i--) {
    positions[i] = j;
    j = from[i][j];
  }
  return FuzzyMatch(best, positions);
}

/// An item paired with its fuzzy match.
class FuzzyResult<T> {
  const FuzzyResult(this.item, this.match);

  final T item;
  final FuzzyMatch match;
}

/// Filters and ranks [items] by how well [textOf] matches [query].
///
/// With an empty query every item is returned in its original order.
List<FuzzyResult<T>> fuzzyRank<T>(
  String query,
  Iterable<T> items,
  String Function(T) textOf, {
  int? limit,
}) {
  final results = <FuzzyResult<T>>[];
  for (final item in items) {
    final m = fuzzyMatch(query, textOf(item));
    if (m != null) results.add(FuzzyResult<T>(item, m));
  }
  if (query.trim().isNotEmpty) {
    results.sort((a, b) {
      final c = b.match.score.compareTo(a.match.score);
      if (c != 0) return c;
      final la = textOf(a.item).length;
      final lb = textOf(b.item).length;
      if (la != lb) return la.compareTo(lb);
      return textOf(
        a.item,
      ).toLowerCase().compareTo(textOf(b.item).toLowerCase());
    });
  }
  return limit != null && results.length > limit
      ? results.sublist(0, limit)
      : results;
}
