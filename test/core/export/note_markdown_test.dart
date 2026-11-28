import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/export/note_markdown.dart';
import 'package:linked_notes/core/models/note.dart';

void main() {
  final note = Note(
    id: 'id-1',
    title: 'Graph: "theory"',
    body: '# Heading\n\nSee [[Other]] #math',
    createdAt: DateTime.utc(2025, 3, 4, 5, 6, 7),
    updatedAt: DateTime.utc(2025, 3, 5, 5, 6, 7),
    pinned: true,
    tags: const ['math', 'cs/graphs'],
  );

  group('note markdown codec', () {
    test('round trip preserves the note', () {
      final decoded = decodeNoteMarkdown(
        encodeNoteMarkdown(note),
        fallbackTitle: 'ignored',
      );
      expect(decoded, equals(note));
    });

    test('front matter appears at the top of the file', () {
      final text = encodeNoteMarkdown(note);
      expect(text.startsWith('---\nid: "id-1"\n'), isTrue);
      expect(text.contains('\n---\n\n# Heading'), isTrue);
    });

    test('plain markdown files get fallbacks', () {
      final date = DateTime.utc(2024, 1, 1);
      final n = decodeNoteMarkdown(
        '# Hello\n',
        fallbackTitle: 'My File',
        fallbackDate: date,
        newId: () => 'new-id',
      );
      expect(n.id, 'new-id');
      expect(n.title, 'My File');
      expect(n.body, '# Hello\n');
      expect(n.createdAt, date);
      expect(n.updatedAt, date);
      expect(n.pinned, isFalse);
    });

    test('tags are normalised and de-duplicated', () {
      final n = decodeNoteMarkdown(
        '---\ntags: ["#Foo", "foo", "Bar/"]\n---\nx',
        fallbackTitle: 't',
      );
      expect(n.tags, ['foo', 'bar']);
    });
  });
}
