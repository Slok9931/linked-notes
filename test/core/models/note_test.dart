import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/models/note.dart';

void main() {
  final created = DateTime.utc(2025, 1, 2, 3, 4, 5);
  final base = Note(
    id: 'a1',
    title: 'Hello',
    body: 'World',
    createdAt: created,
    updatedAt: created,
    tags: const ['x', 'y/z'],
  );

  group('Note', () {
    test('json round trip preserves every field', () {
      final copy = Note.fromJson(base.copyWith(pinned: true).toJson());
      expect(copy, equals(base.copyWith(pinned: true)));
    });

    test('copyWith keeps id and createdAt', () {
      final next = base.copyWith(title: 'New');
      expect(next.id, 'a1');
      expect(next.createdAt, created);
      expect(next.title, 'New');
    });

    test('fromJson tolerates missing optional fields', () {
      final n = Note.fromJson(<String, Object?>{'id': 'q', 'title': 'T'});
      expect(n.body, '');
      expect(n.pinned, isFalse);
      expect(n.tags, isEmpty);
      expect(n.updatedAt, n.createdAt);
    });

    test('fromJson rejects missing id', () {
      expect(
        () => Note.fromJson(<String, Object?>{'title': 'T'}),
        throwsA(isA<FormatException>()),
      );
    });

    test('equality compares tags by value', () {
      expect(base == base.copyWith(tags: ['x', 'y/z']), isTrue);
      expect(base == base.copyWith(tags: ['x']), isFalse);
    });
  });
}
