final RegExp _taskLine = RegExp(
  r'^([ \t]*(?:[-*+]|\d{1,9}[.)])[ \t]+\[)([ xX])(\][ \t]+.*)$',
);
final RegExp _fence = RegExp(r'^ {0,3}(`{3,}|~{3,})');

/// Toggles the [index]-th top-level checkbox of [source] (document order)
/// between `[ ]` and `[x]`.
///
/// Checkboxes inside fenced code and blockquotes are not counted, matching
/// what the rendered view lets the reader toggle. Returns [source]
/// unchanged when there is no such checkbox.
String toggleTask(String source, int index) {
  final lines = source.split('\n');
  String? fence;
  var seen = 0;
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    final f = _fence.firstMatch(line);
    if (fence != null) {
      if (f != null &&
          f.group(1)![0] == fence[0] &&
          f.group(1)!.length >= fence.length &&
          line.trim().length == f.group(1)!.length) {
        fence = null;
      }
      continue;
    }
    if (f != null) {
      fence = f.group(1);
      continue;
    }
    final m = _taskLine.firstMatch(line.replaceAll('\r', ''));
    if (m == null) continue;
    if (seen++ != index) continue;
    final mark = m.group(2) == ' ' ? 'x' : ' ';
    final cr = line.endsWith('\r') ? '\r' : '';
    lines[i] = '${m.group(1)}$mark${m.group(3)}$cr';
    return lines.join('\n');
  }
  return source;
}
