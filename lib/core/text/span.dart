/// A half-open `[start, end)` range of UTF-16 code units in a string.
class Span {
  const Span(this.start, this.end)
    : assert(start <= end, 'start must not exceed end');

  final int start;
  final int end;

  int get length => end - start;

  bool contains(int index) => index >= start && index < end;

  bool overlaps(Span other) => start < other.end && other.start < end;

  @override
  bool operator ==(Object other) =>
      other is Span && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'Span($start, $end)';
}

/// Returns true when [index] falls inside any of [spans].
bool isInsideAny(List<Span> spans, int index) {
  for (final s in spans) {
    if (s.contains(index)) return true;
  }
  return false;
}
