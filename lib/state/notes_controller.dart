import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:linked_notes/core/graph/graph_data.dart';
import 'package:linked_notes/core/links/link_index.dart';
import 'package:linked_notes/core/links/link_rewriter.dart';
import 'package:linked_notes/core/models/note.dart';
import 'package:linked_notes/core/search/fuzzy.dart';
import 'package:linked_notes/core/search/search_index.dart';
import 'package:linked_notes/core/tags/tag_parser.dart';
import 'package:linked_notes/core/tags/tag_tree.dart';
import 'package:linked_notes/core/text/normalize.dart';
import 'package:linked_notes/core/util/ids.dart';
import 'package:linked_notes/data/markdown_archive.dart';
import 'package:linked_notes/data/note_repository.dart';

/// Outcome of renaming a note.
enum RenameResult { renamed, unchanged, empty, duplicate }

/// What happened during an import.
class ImportSummary {
  const ImportSummary({
    this.added = 0,
    this.updated = 0,
    this.skipped = 0,
    this.unreadable = 0,
  });

  final int added;
  final int updated;

  /// Duplicates and older copies that were left untouched.
  final int skipped;

  /// Files that could not be read at all.
  final int unreadable;
}

/// Owns the notes in memory, persists changes through a [NoteRepository]
/// and notifies the UI. Derived data (links, search, tags, graph) is
/// exposed through getters that are added in later commits.
class NotesController extends ChangeNotifier {
  NotesController(
    this._repository, {
    DateTime Function()? clock,
    String Function()? idGenerator,
  }) : _now = clock ?? DateTime.now,
       _newId = idGenerator ?? generateId;

  final NoteRepository _repository;
  final DateTime Function() _now;
  final String Function() _newId;
  final Map<String, Note> _notes = <String, Note>{};

  final SearchIndex _search = SearchIndex();
  final Set<String> _dirty = <String>{};
  LinkIndex? _linkIndex;
  GraphData? _graph;
  Map<String, Set<String>>? _tagIndex;

  bool _loaded = false;
  String? _saveError;

  bool get isLoaded => _loaded;

  /// Message of the last failed save, cleared by the next successful one.
  String? get saveError => _saveError;

  int get noteCount => _notes.length;

  Future<void> load() async {
    final loaded = await _repository.loadAll();
    _notes
      ..clear()
      ..addEntries(loaded.map((n) => MapEntry(n.id, n)));
    _search.clear();
    _dirty
      ..clear()
      ..addAll(_notes.keys);
    _invalidate();
    _loaded = true;
    notifyListeners();
  }

  /// All notes: pinned first, then most recently updated.
  List<Note> get notes {
    final list = _notes.values.toList()
      ..sort((a, b) {
        if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
        final c = b.updatedAt.compareTo(a.updatedAt);
        return c != 0
            ? c
            : a.title.toLowerCase().compareTo(b.title.toLowerCase());
      });
    return list;
  }

  Note? byId(String id) => _notes[id];

  /// Creates a note. A blank [title] becomes "Untitled"; clashes with an
  /// existing title get a numeric suffix so titles stay unique.
  Future<Note> createNote({String title = '', String body = ''}) async {
    final now = _now().toUtc();
    final note = Note(
      id: _newId(),
      title: _uniqueTitle(title.trim().isEmpty ? 'Untitled' : title.trim()),
      body: body,
      createdAt: now,
      updatedAt: now,
    );
    await _put(note);
    return note;
  }

  String _uniqueTitle(String base, {String? ignoreId}) {
    bool taken(String t) => _notes.values.any(
      (n) => n.id != ignoreId && normalizeTitle(n.title) == normalizeTitle(t),
    );
    if (!taken(base)) return base;
    var n = 2;
    while (taken('$base $n')) {
      n++;
    }
    return '$base $n';
  }

  Future<void> _put(Note note) async {
    _notes[note.id] = note;
    _touch(note.id);
    notifyListeners();
    await _persist(() => _repository.save(note));
  }

  Future<void> _persist(Future<void> Function() action) async {
    try {
      await action();
      if (_saveError != null) {
        _saveError = null;
        notifyListeners();
      }
    } on Object catch (e) {
      _saveError = e.toString();
      notifyListeners();
    }
  }

  /// Replaces the body of a note and bumps its update time.
  Future<void> updateBody(String id, String body) async {
    final note = _notes[id];
    if (note == null || note.body == body) return;
    await _put(note.copyWith(body: body, updatedAt: _now().toUtc()));
  }

  Future<void> delete(String id) async {
    if (_notes.remove(id) == null) return;
    _touch(id);
    notifyListeners();
    await _persist(() => _repository.delete(id));
  }

  Future<void> togglePin(String id) async {
    final note = _notes[id];
    if (note == null) return;
    // Pinning is organisation, not an edit: keep the update time.
    await _put(note.copyWith(pinned: !note.pinned));
  }

  /// Replaces the explicitly attached tags (normalised, de-duplicated).
  Future<void> setTags(String id, Iterable<String> tags) async {
    final note = _notes[id];
    if (note == null) return;
    final cleaned = <String>{for (final t in tags) normalizeTag(t)}
      ..removeWhere((t) => t.isEmpty);
    await _put(
      note.copyWith(tags: cleaned.toList(), updatedAt: _now().toUtc()),
    );
  }

  /// Renames a note and rewrites `[[wikilinks]]` in every note that pointed
  /// at the old title so no links break.
  Future<RenameResult> rename(String id, String newTitle) async {
    final note = _notes[id];
    final title = newTitle.trim();
    if (note == null || title.isEmpty) return RenameResult.empty;
    if (title == note.title) return RenameResult.unchanged;
    final clash = _notes.values.any(
      (n) => n.id != id && normalizeTitle(n.title) == normalizeTitle(title),
    );
    if (clash) return RenameResult.duplicate;

    final now = _now().toUtc();
    final changed = <Note>[];
    for (final other in _notes.values) {
      final body = rewriteWikiLinks(other.body, note.title, title);
      if (other.id == id) {
        changed.add(other.copyWith(title: title, body: body, updatedAt: now));
      } else if (body != other.body) {
        changed.add(other.copyWith(body: body, updatedAt: now));
      }
    }
    for (final n in changed) {
      _notes[n.id] = n;
      _touch(n.id);
    }
    notifyListeners();
    await _persist(() => _repository.saveAll(changed));
    return RenameResult.renamed;
  }

  // ---------------------------------------------------------------------
  // Derived data. Everything below is computed lazily and cached until the
  // next change.

  void _touch(String id) {
    _dirty.add(id);
    _invalidate();
  }

  void _invalidate() {
    _linkIndex = null;
    _graph = null;
    _tagIndex = null;
  }

  /// Resolved links, backlinks and unlinked mentions.
  LinkIndex get links => _linkIndex ??= LinkIndex.build(_notes.values);

  /// Explicit tags plus inline `#tags` of a note (normalised).
  Set<String> tagsOf(Note note) => <String>{
    for (final t in note.tags) normalizeTag(t),
    ...extractTags(note.body),
  }..removeWhere((t) => t.isEmpty);

  /// Note ids grouped by tag.
  Map<String, Set<String>> get noteIdsByTag {
    return _tagIndex ??= () {
      final map = <String, Set<String>>{};
      for (final n in _notes.values) {
        for (final t in tagsOf(n)) {
          map.putIfAbsent(t, () => <String>{}).add(n.id);
        }
      }
      return map;
    }();
  }

  /// Hierarchical tag view for the tags screen.
  List<TagNode> get tagTree => buildTagTree(noteIdsByTag);

  /// The graph of all notes and their links.
  GraphData get graph => _graph ??= GraphData.fromNotes(_notes.values, links);

  void _syncSearch() {
    for (final id in _dirty) {
      final note = _notes[id];
      if (note == null) {
        _search.remove(id);
      } else {
        _search.upsert(
          SearchDocument(
            id: note.id,
            title: note.title,
            body: note.body,
            updatedAt: note.updatedAt,
            tags: tagsOf(note),
          ),
        );
      }
    }
    _dirty.clear();
  }

  /// Full-text search with optional tag filters.
  List<SearchHit> search(String query, {Set<String> tags = const <String>{}}) {
    _syncSearch();
    return _search.search(query, tags: tags);
  }

  /// Fuzzy title search for the quick switcher. An empty query lists the
  /// notes in their default order.
  List<FuzzyResult<Note>> quickSwitch(String query, {int limit = 30}) =>
      fuzzyRank<Note>(query, notes, (n) => n.title, limit: limit);

  /// Creates the note an unresolved `[[title]]` points at.
  Future<Note> createFromLink(String title) {
    final existing = links.resolve(title);
    if (existing != null) return Future<Note>.value(existing);
    return createNote(title: title);
  }

  /// Merges imported notes into the collection.
  ///
  /// A note with a known id replaces the existing one only if it is newer;
  /// a note whose title already exists under a different id is skipped as a
  /// duplicate; everything else is added.
  Future<ImportSummary> importNotes(
    Iterable<Note> incoming, {
    int unreadable = 0,
  }) async {
    var added = 0;
    var updated = 0;
    var skipped = 0;
    final changed = <Note>[];
    for (final note in incoming) {
      final existing = _notes[note.id];
      if (existing != null) {
        if (note.updatedAt.isAfter(existing.updatedAt)) {
          _notes[note.id] = note;
          changed.add(note);
          updated++;
        } else {
          skipped++;
        }
        continue;
      }
      final clash = _notes.values.any(
        (n) => normalizeTitle(n.title) == normalizeTitle(note.title),
      );
      if (clash) {
        skipped++;
        continue;
      }
      _notes[note.id] = note;
      changed.add(note);
      added++;
    }
    if (changed.isNotEmpty) {
      changed.forEach((n) => _touch(n.id));
      notifyListeners();
      await _persist(() => _repository.saveAll(changed));
    }
    return ImportSummary(
      added: added,
      updated: updated,
      skipped: skipped,
      unreadable: unreadable,
    );
  }

  /// Writes all notes as `.md` files into [directory].
  Future<int> exportTo(
    Directory directory, {
    MarkdownArchive archive = const MarkdownArchive(),
  }) async => (await archive.exportTo(directory, notes)).count;

  /// Imports every markdown file found under [directory].
  Future<ImportSummary> importFrom(
    Directory directory, {
    MarkdownArchive archive = const MarkdownArchive(),
  }) async {
    final result = await archive.importFrom(directory);
    return importNotes(result.notes, unreadable: result.skippedFiles.length);
  }

  /// Turns a plain-text mention of [targetId]'s title into a wikilink.
  ///
  /// The original wording is kept as an alias when its spelling differs from
  /// the title: "graph theory" becomes `[[Graph Theory|graph theory]]`.
  /// Returns false if the mention no longer matches the note text.
  Future<bool> linkMention(String targetId, Mention mention) async {
    final target = _notes[targetId];
    final source = _notes[mention.noteId];
    if (target == null || source == null) return false;
    final body = source.body;
    if (mention.start < 0 ||
        mention.end > body.length ||
        mention.start >= mention.end) {
      return false;
    }
    final original = body.substring(mention.start, mention.end);
    if (normalizeTitle(original) != normalizeTitle(target.title)) return false;
    final link = original == target.title
        ? '[[${target.title}]]'
        : '[[${target.title}|$original]]';
    final next = body.replaceRange(mention.start, mention.end, link);
    await updateBody(source.id, next);
    return true;
  }
}
