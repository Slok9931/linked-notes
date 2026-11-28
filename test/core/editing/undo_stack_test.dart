import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/editing/undo_stack.dart';

void main() {
  group('UndoStack', () {
    test('starts with nothing to undo or redo', () {
      final s = UndoStack<String>('a');
      expect(s.current, 'a');
      expect(s.canUndo, isFalse);
      expect(s.canRedo, isFalse);
      expect(s.undo(), isNull);
      expect(s.redo(), isNull);
    });

    test('undo and redo walk the history', () {
      final s = UndoStack<String>('a')
        ..push('b')
        ..push('c');
      expect(s.undo(), 'b');
      expect(s.undo(), 'a');
      expect(s.undo(), isNull);
      expect(s.redo(), 'b');
      expect(s.redo(), 'c');
      expect(s.canRedo, isFalse);
    });

    test('pushing after undo discards the redo branch', () {
      final s = UndoStack<String>('a')
        ..push('b')
        ..push('c')
        ..undo()
        ..push('d');
      expect(s.canRedo, isFalse);
      expect(s.undo(), 'b');
    });

    test('equal states are ignored', () {
      final s = UndoStack<String>('a')..push('a');
      expect(s.canUndo, isFalse);
    });

    test('coalesce merges bursts but keeps the initial state', () {
      final s = UndoStack<String>('')
        ..push('h')
        ..push('he', coalesce: true)
        ..push('hel', coalesce: true);
      expect(s.undo(), '');
      expect(s.canUndo, isFalse);
      expect(s.redo(), 'hel');
    });

    test('limit drops the oldest snapshots', () {
      final s = UndoStack<int>(0, limit: 3)
        ..push(1)
        ..push(2)
        ..push(3);
      expect(s.undo(), 2);
      expect(s.undo(), 1);
      expect(s.undo(), isNull);
    });

    test('reset clears history', () {
      final s = UndoStack<int>(0)
        ..push(1)
        ..reset(9);
      expect(s.current, 9);
      expect(s.canUndo, isFalse);
    });
  });
}
