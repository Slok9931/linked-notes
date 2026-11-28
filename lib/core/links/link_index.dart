import 'package:linked_notes/core/links/wikilink.dart';
import 'package:linked_notes/core/models/note.dart';
import 'package:linked_notes/core/text/normalize.dart';

/// Resolved link graph for a set of notes.
///
/// Build once per change with [LinkIndex.build]; queries are cheap.
class LinkIndex {
  LinkIndex._(this._byTitle, this._byId, this._links, this._outgoing);

  factory LinkIndex.build(Iterable<Note> notes) {
    final byId = <String, Note>{for (final n in notes) n.id: n};
    final byTitle = <String, Note>{};
    // When two notes share a title the oldest one wins deterministically.
    final ordered = byId.values.toList()
      ..sort((a, b) {
        final c = a.createdAt.compareTo(b.createdAt);
        return c != 0 ? c : a.id.compareTo(b.id);
      });
    for (final n in ordered) {
      byTitle.putIfAbsent(normalizeTitle(n.title), () => n);
    }

    final links = <String, List<WikiLink>>{};
    final outgoing = <String, List<String>>{};
    for (final n in byId.values) {
      final found = extractWikiLinks(n.body);
      links[n.id] = found;
      final targets = <String>[];
      for (final l in found) {
        final target = byTitle[normalizeTitle(l.target)];
        if (target != null &&
            target.id != n.id &&
            !targets.contains(target.id)) {
          targets.add(target.id);
        }
      }
      outgoing[n.id] = targets;
    }
    return LinkIndex._(byTitle, byId, links, outgoing);
  }

  final Map<String, Note> _byTitle;
  final Map<String, Note> _byId;
  final Map<String, List<WikiLink>> _links;
  final Map<String, List<String>> _outgoing;

  /// Finds the note whose title matches [title] (case/space-insensitive).
  Note? resolve(String title) => _byTitle[normalizeTitle(title)];

  bool isResolved(String title) => resolve(title) != null;

  /// Ids of notes that [noteId] links to (resolved, unique, no self-links).
  List<String> outgoing(String noteId) => _outgoing[noteId] ?? const <String>[];

  /// Raw wikilinks found in a note, including unresolved ones.
  List<WikiLink> linksIn(String noteId) => _links[noteId] ?? const <WikiLink>[];
}
