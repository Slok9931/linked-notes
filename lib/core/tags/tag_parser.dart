import 'package:linked_notes/core/text/code_ranges.dart';
import 'package:linked_notes/core/text/span.dart';

bool _isTagChar(int c) {
  if (c >= 0x30 && c <= 0x39) return true; // 0-9
  if (c >= 0x41 && c <= 0x5A) return true; // A-Z
  if (c >= 0x61 && c <= 0x7A) return true; // a-z
  if (c == 0x5F || c == 0x2D || c == 0x2F) return true; // _ - /
  if (c > 0x7F) {
    // Non-ASCII letters are allowed; exclude common Unicode spaces.
    return c != 0xA0 && !(c >= 0x2000 && c <= 0x200B) && c != 0x3000;
  }
  return false;
}

bool _canPrecedeTag(int c) {
  if (c == 0x20 || c == 0x09 || c == 0x0A || c == 0x0D) return true;
  return '([{>,;"\''.codeUnits.contains(c);
}

/// If a valid `#tag` starts at [hashIndex] in [text], returns the exclusive
/// end offset of the tag; otherwise -1.
///
/// A tag must start at the beginning of the text or follow whitespace or an
/// opening punctuation mark, and contain at least one letter. `# Heading`
/// (hash followed by a space) is not a tag.
int tagEndAt(String text, int hashIndex) {
  if (hashIndex < 0 ||
      hashIndex >= text.length ||
      text.codeUnitAt(hashIndex) != 0x23) {
    return -1;
  }
  if (hashIndex > 0 && !_canPrecedeTag(text.codeUnitAt(hashIndex - 1))) {
    return -1;
  }
  var end = hashIndex + 1;
  while (end < text.length && _isTagChar(text.codeUnitAt(end))) {
    end++;
  }
  // Trailing separators belong to the surrounding prose, not the tag.
  while (end > hashIndex + 1) {
    final c = text.codeUnitAt(end - 1);
    if (c == 0x2F || c == 0x2D) {
      end--;
    } else {
      break;
    }
  }
  final name = text.substring(hashIndex + 1, end);
  if (name.isEmpty || name.startsWith('/') || name.contains('//')) return -1;
  final hasLetter = name.codeUnits.any(
    (c) => !(c >= 0x30 && c <= 0x39) && c != 0x5F && c != 0x2D && c != 0x2F,
  );
  return hasLetter ? end : -1;
}

/// Normalises a tag for comparison and storage: no leading `#`, lower-case.
String normalizeTag(String tag) {
  var t = tag.trim();
  while (t.startsWith('#')) {
    t = t.substring(1);
  }
  while (t.endsWith('/')) {
    t = t.substring(0, t.length - 1);
  }
  return t.toLowerCase();
}

/// Extracts unique, normalised inline tags from [text] in order of first
/// appearance. Code blocks and inline code are skipped.
List<String> extractTags(String text) {
  final code = findCodeRanges(text);
  final seen = <String>{};
  final out = <String>[];
  var i = text.indexOf('#');
  while (i != -1) {
    if (!isInsideAny(code, i)) {
      final end = tagEndAt(text, i);
      if (end != -1) {
        final tag = normalizeTag(text.substring(i + 1, end));
        if (seen.add(tag)) out.add(tag);
        i = text.indexOf('#', end);
        continue;
      }
    }
    i = text.indexOf('#', i + 1);
  }
  return out;
}

/// Returns the tag and every ancestor of a nested tag, shallowest first.
///
/// `project/app/ui` -> `[project, project/app, project/app/ui]`.
List<String> tagAncestors(String tag) {
  final parts = tag.split('/');
  return <String>[
    for (var i = 1; i <= parts.length; i++) parts.take(i).join('/'),
  ];
}

/// True when [tag] equals [filter] or is nested beneath it.
bool tagMatchesFilter(String tag, String filter) {
  return tag == filter || tag.startsWith('$filter/');
}
