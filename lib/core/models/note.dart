/// A single note. Pure Dart: no Flutter imports.
class Note {
  const Note({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.updatedAt,
    this.pinned = false,
    this.tags = const <String>[],
  });

  factory Note.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final title = json['title'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('Note JSON is missing a valid "id".');
    }
    if (title is! String) {
      throw const FormatException('Note JSON is missing a valid "title".');
    }
    final created = _parseDate(json['createdAt']) ?? DateTime.now().toUtc();
    final updated = _parseDate(json['updatedAt']) ?? created;
    final rawTags = json['tags'];
    return Note(
      id: id,
      title: title,
      body: json['body'] is String ? json['body']! as String : '',
      createdAt: created,
      updatedAt: updated,
      pinned: json['pinned'] == true,
      tags: rawTags is List
          ? List<String>.unmodifiable(rawTags.whereType<String>())
          : const <String>[],
    );
  }

  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool pinned;

  /// Tags explicitly attached to the note (without the leading `#`).
  /// Inline `#tags` found in the body are derived, not stored here.
  final List<String> tags;

  Note copyWith({
    String? title,
    String? body,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? pinned,
    List<String>? tags,
  }) {
    return Note(
      id: id,
      title: title ?? this.title,
      body: body ?? this.body,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      pinned: pinned ?? this.pinned,
      tags: tags ?? this.tags,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'title': title,
    'body': body,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
    'pinned': pinned,
    'tags': tags,
  };

  static DateTime? _parseDate(Object? value) {
    if (value is! String) return null;
    return DateTime.tryParse(value)?.toUtc();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! Note) return false;
    if (tags.length != other.tags.length) return false;
    for (var i = 0; i < tags.length; i++) {
      if (tags[i] != other.tags[i]) return false;
    }
    return id == other.id &&
        title == other.title &&
        body == other.body &&
        createdAt == other.createdAt &&
        updatedAt == other.updatedAt &&
        pinned == other.pinned;
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    body,
    createdAt,
    updatedAt,
    pinned,
    Object.hashAll(tags),
  );

  @override
  String toString() => 'Note($id, "$title")';
}
