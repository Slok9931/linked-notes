import 'package:flutter/foundation.dart';
import 'package:linked_notes/core/links/link_rewriter.dart';
import 'package:linked_notes/core/models/note.dart';
import 'package:linked_notes/core/tags/tag_parser.dart';
import 'package:linked_notes/core/text/normalize.dart';
import 'package:linked_notes/core/util/ids.dart';
import 'package:linked_notes/data/note_repository.dart';

/// Outcome of renaming a note.
enum RenameResult { renamed, unchanged, empty, duplicate }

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
    }
    notifyListeners();
    await _persist(() => _repository.saveAll(changed));
    return RenameResult.renamed;
  }
}
