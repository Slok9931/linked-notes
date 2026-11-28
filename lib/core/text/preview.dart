final RegExp _fenceLine = RegExp(r'^ {0,3}(`{3,}|~{3,})');
final RegExp _leading = RegExp(
  r'^\s*(?:#{1,6}\s+|>\s?|[-*+]\s+(?:\[[ xX]\]\s+)?|\d{1,9}[.)]\s+)',
);

/// A short plain-text preview of markdown for list rows: the first lines of
/// prose with block markers and wikilink brackets removed.
String plainPreview(String markdown, {int maxLength = 110}) {
  final parts = <String>[];
  var inFence = false;
  for (final raw in markdown.split('\n')) {
    if (_fenceLine.hasMatch(raw)) {
      inFence = !inFence;
      continue;
    }
    if (inFence) continue;
    var line = raw.replaceFirst(_leading, '').trim();
    line = line
        .replaceAllMapped(
          RegExp(r'\[\[([^\[\]|]+)\|([^\[\]]*)\]\]'),
          (m) => m.group(2)!.isEmpty ? m.group(1)! : m.group(2)!,
        )
        .replaceAllMapped(RegExp(r'\[\[([^\[\]]+)\]\]'), (m) => m.group(1)!)
        .replaceAll(RegExp(r'[*_`]+'), '')
        .trim();
    if (line.isEmpty) continue;
    parts.add(line);
    if (parts.join(' ').length >= maxLength) break;
  }
  final text = parts.join(' ');
  if (text.length <= maxLength) return text;
  return '${text.substring(0, maxLength).trimRight()}…';
}
