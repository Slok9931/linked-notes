import 'package:linked_notes/core/links/wikilink.dart';
import 'package:linked_notes/core/models/note.dart';
import 'package:linked_notes/core/text/code_ranges.dart';
import 'package:linked_notes/core/text/excerpt.dart';
import 'package:linked_notes/core/text/normalize.dart';
import 'package:linked_notes/core/text/span.dart';

/// A place in another note that refers to a given note.
class Mention {
  const Mention({
    required this.noteId,
    required this.snippet,
    required this.start,
    required this.end,
  });

  final String noteId;

  /// One-line context around the mention.
  final String snippet;

  /// Offsets of the mention inside the source note body.
  final int start;
  final int end;
}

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

  /// Unresolved link targets across all notes, with the number of notes that
  /// reference each. Keys keep the spelling of the first occurrence.
  Map<String, int> unresolvedTargets() {
    final counts = <String, int>{};
    final spelling = <String, String>{};
    for (final entry in _links.entries) {
      final seen = <String>{};
      for (final l in entry.value) {
        final key = normalizeTitle(l.target);
        if (isResolved(l.target) || !seen.add(key)) continue;
        final name = spelling.putIfAbsent(key, () => l.target);
        counts[name] = (counts[name] ?? 0) + 1;
      }
    }
    return counts;
  }

  /// Distinct unresolved targets referenced by one note, in document order.
  List<String> unresolvedIn(String noteId) {
    final seen = <String>{};
    return <String>[
      for (final l in linksIn(noteId))
        if (!isResolved(l.target) && seen.add(normalizeTitle(l.target)))
          l.target,
    ];
  }

  /// Raw wikilinks found in a note, including unresolved ones.
  List<WikiLink> linksIn(String noteId) => _links[noteId] ?? const <WikiLink>[];

  /// Notes that link to [noteId] with a `[[wikilink]]` ("Linked mentions").
  ///
  /// One entry per link occurrence, ordered by most recently updated note.
  List<Mention> linkedMentions(String noteId) {
    final out = <Mention>[];
    for (final source in _sortedByRecency()) {
      if (source.id == noteId) continue;
      for (final l in linksIn(source.id)) {
        if (resolve(l.target)?.id != noteId) continue;
        out.add(
          Mention(
            noteId: source.id,
            snippet: excerptAround(source.body, l.start, l.end),
            start: l.start,
            end: l.end,
          ),
        );
      }
    }
    return out;
  }

  /// Notes that mention the title of [noteId] as plain text ("Unlinked
  /// mentions"). Text inside wikilinks and code is ignored, and notes that
  /// already link to the target are left out (they are linked mentions).
  List<Mention> unlinkedMentions(String noteId) {
    final target = _byId[noteId];
    if (target == null) return const <Mention>[];
    final title = target.title.trim();
    if (title.isEmpty) return const <Mention>[];
    final pattern = RegExp(
      RegExp.escape(title).replaceAll(RegExp(r'\s+'), r'\s+'),
      caseSensitive: false,
    );
    final out = <Mention>[];
    for (final source in _sortedByRecency()) {
      if (source.id == noteId) continue;
      if (outgoing(source.id).contains(noteId)) continue;
      final skip = <Span>[
        ...findCodeRanges(source.body),
        for (final l in linksIn(source.id)) Span(l.start, l.end),
      ];
      for (final m in pattern.allMatches(source.body)) {
        if (isInsideAny(skip, m.start) || !_isWholeWord(source.body, m)) {
          continue;
        }
        out.add(
          Mention(
            noteId: source.id,
            snippet: excerptAround(source.body, m.start, m.end),
            start: m.start,
            end: m.end,
          ),
        );
      }
    }
    return out;
  }

  List<Note> _sortedByRecency() {
    final list = _byId.values.toList()
      ..sort((a, b) {
        final c = b.updatedAt.compareTo(a.updatedAt);
        return c != 0 ? c : a.title.compareTo(b.title);
      });
    return list;
  }
}

bool _isLetterOrDigit(String ch) =>
    RegExp(r'[\p{L}\p{N}_]', unicode: true).hasMatch(ch);

bool _isWholeWord(String text, Match m) {
  final before = m.start > 0 ? text[m.start - 1] : '';
  final after = m.end < text.length ? text[m.end] : '';
  return (before.isEmpty || !_isLetterOrDigit(before)) &&
      (after.isEmpty || !_isLetterOrDigit(after));
}
