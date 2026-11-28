import 'package:linked_notes/core/links/wikilink.dart';
import 'package:linked_notes/core/text/normalize.dart';

/// Rewrites every wikilink in [body] that points at [oldTitle] so it points
/// at [newTitle], keeping aliases. Used when a note is renamed.
///
/// `[[Old]]` becomes `[[New]]`; `[[Old|shown]]` becomes `[[New|shown]]`.
String rewriteWikiLinks(String body, String oldTitle, String newTitle) {
  final oldKey = normalizeTitle(oldTitle);
  final links = extractWikiLinks(
    body,
  ).where((l) => normalizeTitle(l.target) == oldKey).toList();
  if (links.isEmpty) return body;
  final out = StringBuffer();
  var cursor = 0;
  for (final l in links) {
    out.write(body.substring(cursor, l.start));
    out.write(l.alias == null ? '[[$newTitle]]' : '[[$newTitle|${l.alias}]]');
    cursor = l.end;
  }
  out.write(body.substring(cursor));
  return out.toString();
}
