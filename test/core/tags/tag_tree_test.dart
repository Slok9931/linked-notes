import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/tags/tag_tree.dart';

void main() {
  test('creates implicit ancestors and aggregates counts', () {
    final roots = buildTagTree(<String, Set<String>>{
      'project/app': {'n1', 'n2'},
      'project/web': {'n2', 'n3'},
      'life': {'n4'},
    });
    expect(roots.map((r) => r.name), ['life', 'project']);
    final project = roots[1];
    expect(project.directNoteIds, isEmpty);
    expect(project.count, 3);
    expect(project.children.map((c) => c.path), ['project/app', 'project/web']);
    expect(project.children.first.count, 2);
  });

  test('a note using both parent and child is counted once', () {
    final roots = buildTagTree(<String, Set<String>>{
      'a': {'n1'},
      'a/b': {'n1'},
    });
    expect(roots.single.count, 1);
    expect(roots.single.children.single.count, 1);
  });
}
