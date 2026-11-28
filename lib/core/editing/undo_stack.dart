/// A linear undo/redo history of immutable snapshots.
///
/// Pushing after an undo discards the redo branch. Consecutive pushes can be
/// coalesced so a burst of typing becomes one undo step.
class UndoStack<T> {
  UndoStack(T initial, {this.limit = 200})
    : assert(limit >= 2, 'limit must allow at least one undo step'),
      _history = <T>[initial];

  /// Maximum number of snapshots kept (including the current one).
  final int limit;

  final List<T> _history;
  int _index = 0;

  T get current => _history[_index];

  bool get canUndo => _index > 0;
  bool get canRedo => _index < _history.length - 1;

  /// Records a new state. Equal states are ignored.
  ///
  /// With [coalesce] the new state replaces the current one instead of
  /// creating another undo step (the very first state is never replaced).
  void push(T value, {bool coalesce = false}) {
    if (value == current) return;
    if (_index < _history.length - 1) {
      _history.removeRange(_index + 1, _history.length);
    }
    if (coalesce && _index > 0) {
      _history[_index] = value;
      return;
    }
    _history.add(value);
    _index++;
    if (_history.length > limit) {
      _history.removeAt(0);
      _index--;
    }
  }

  /// Steps back and returns the restored state, or null if at the start.
  T? undo() {
    if (!canUndo) return null;
    _index--;
    return current;
  }

  /// Steps forward and returns the restored state, or null if at the end.
  T? redo() {
    if (!canRedo) return null;
    _index++;
    return current;
  }

  /// Drops all history and starts again from [value].
  void reset(T value) {
    _history
      ..clear()
      ..add(value);
    _index = 0;
  }
}
