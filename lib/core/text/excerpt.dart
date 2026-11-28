/// Returns a single-line excerpt of [text] around `[start, end)`, extended by
/// [radius] characters on each side but never beyond the surrounding line.
/// An ellipsis marks truncated sides.
String excerptAround(String text, int start, int end, {int radius = 60}) {
  var lineStart = text.lastIndexOf('\n', start > 0 ? start - 1 : 0);
  lineStart = lineStart == -1 || start == 0 ? 0 : lineStart + 1;
  var lineEnd = text.indexOf('\n', end);
  if (lineEnd == -1) lineEnd = text.length;

  final from = (start - radius) < lineStart ? lineStart : start - radius;
  final to = (end + radius) > lineEnd ? lineEnd : end + radius;
  final prefix = from > lineStart ? '…' : '';
  final suffix = to < lineEnd ? '…' : '';
  return '$prefix${text.substring(from, to).trim()}$suffix';
}
