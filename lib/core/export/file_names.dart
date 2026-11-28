final RegExp _illegal = RegExp(r'[<>:"/\\|?*\x00-\x1F]');
final RegExp _reserved = RegExp(
  r'^(con|prn|aux|nul|com[1-9]|lpt[1-9])$',
  caseSensitive: false,
);

/// Turns a note title into a file-system safe base name (no extension).
String safeFileName(String title, {int maxLength = 100}) {
  var name = title.replaceAll(_illegal, ' ').replaceAll(RegExp(r'\s+'), ' ');
  name = name.trim();
  // Trailing dots and spaces are not allowed on Windows.
  while (name.endsWith('.') || name.endsWith(' ')) {
    name = name.substring(0, name.length - 1);
  }
  while (name.startsWith('.')) {
    name = name.substring(1);
  }
  if (name.length > maxLength) name = name.substring(0, maxLength).trimRight();
  if (name.isEmpty) return 'Untitled';
  if (_reserved.hasMatch(name)) return '_$name';
  return name;
}

/// Picks `Name.md`, `Name (2).md`, ... that is not in [used] (compared
/// case-insensitively) and records the choice in [used].
String uniqueMarkdownFileName(String title, Set<String> used) {
  final base = safeFileName(title);
  var candidate = '$base.md';
  var n = 2;
  while (used.contains(candidate.toLowerCase())) {
    candidate = '$base ($n).md';
    n++;
  }
  used.add(candidate.toLowerCase());
  return candidate;
}
