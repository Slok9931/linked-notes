/// A node in the hierarchical tag view (`project` -> `project/app`).
class TagNode {
  TagNode(this.path) : name = path.split('/').last;

  /// Full tag path such as `project/app`.
  final String path;

  /// Last path segment such as `app`.
  final String name;

  /// Ids of notes that carry exactly this tag.
  final Set<String> directNoteIds = <String>{};

  /// Ids of notes carrying this tag or any descendant tag.
  final Set<String> allNoteIds = <String>{};

  final List<TagNode> children = <TagNode>[];

  int get count => allNoteIds.length;
}

/// Builds a sorted tag tree from a `tag -> note ids` map.
///
/// Ancestors that were never used directly (`project` when only
/// `project/app` exists) are created implicitly.
List<TagNode> buildTagTree(Map<String, Set<String>> noteIdsByTag) {
  final nodes = <String, TagNode>{};
  final roots = <TagNode>[];

  TagNode ensure(String path) {
    final existing = nodes[path];
    if (existing != null) return existing;
    final node = TagNode(path);
    nodes[path] = node;
    final slash = path.lastIndexOf('/');
    if (slash == -1) {
      roots.add(node);
    } else {
      ensure(path.substring(0, slash)).children.add(node);
    }
    return node;
  }

  for (final entry in noteIdsByTag.entries) {
    final node = ensure(entry.key);
    node.directNoteIds.addAll(entry.value);
    var path = entry.key;
    while (true) {
      ensure(path).allNoteIds.addAll(entry.value);
      final slash = path.lastIndexOf('/');
      if (slash == -1) break;
      path = path.substring(0, slash);
    }
  }

  void sortRec(List<TagNode> list) {
    list.sort((a, b) => a.name.compareTo(b.name));
    for (final n in list) {
      sortRec(n.children);
    }
  }

  sortRec(roots);
  return roots;
}
