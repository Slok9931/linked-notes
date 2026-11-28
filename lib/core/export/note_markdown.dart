import 'package:linked_notes/core/export/front_matter.dart';
import 'package:linked_notes/core/models/note.dart';
import 'package:linked_notes/core/tags/tag_parser.dart';
import 'package:linked_notes/core/util/ids.dart';

/// Serialises a note as a markdown file with front matter.
String encodeNoteMarkdown(Note note) {
  return writeFrontMatter(<String, Object>{
    'id': note.id,
    'title': note.title,
    'created': note.createdAt.toUtc().toIso8601String(),
    'updated': note.updatedAt.toUtc().toIso8601String(),
    'pinned': note.pinned,
    'tags': note.tags,
  }, note.body);
}

/// Parses a markdown file into a [Note].
///
/// Files without front matter (for example notes written in another
/// editor) are accepted: the title falls back to [fallbackTitle] (usually
/// the file name) and the timestamps to [fallbackDate].
Note decodeNoteMarkdown(
  String content, {
  required String fallbackTitle,
  DateTime? fallbackDate,
  String Function() newId = generateId,
}) {
  final doc = parseFrontMatter(content);
  final data = doc.data;
  final now = (fallbackDate ?? DateTime.now()).toUtc();

  String? text(String key) {
    final v = data[key];
    return v is String && v.trim().isNotEmpty ? v.trim() : null;
  }

  final created = DateTime.tryParse(text('created') ?? '')?.toUtc() ?? now;
  final updated = DateTime.tryParse(text('updated') ?? '')?.toUtc() ?? created;
  final rawTags = data['tags'];
  final tags = <String>{
    if (rawTags is List<String>)
      for (final t in rawTags) normalizeTag(t),
    if (rawTags is String) normalizeTag(rawTags),
  }..removeWhere((t) => t.isEmpty);

  return Note(
    id: text('id') ?? newId(),
    title: text('title') ?? fallbackTitle,
    body: doc.body,
    createdAt: created,
    updatedAt: updated,
    pinned: data['pinned'] == true,
    tags: tags.toList(),
  );
}
