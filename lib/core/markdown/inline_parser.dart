import 'package:linked_notes/core/links/wikilink.dart';
import 'package:linked_notes/core/markdown/ast.dart';
import 'package:linked_notes/core/tags/tag_parser.dart';

const String _escapable = r'\`*_[]#|';

/// Parses inline markdown (code, emphasis, wikilinks, tags) into nodes.
List<Inline> parseInlines(String text) => _InlineParser(text).parse();

class _InlineParser {
  _InlineParser(this.text);

  final String text;
  final List<Inline> _out = <Inline>[];
  final StringBuffer _buf = StringBuffer();
  int _i = 0;

  List<Inline> parse() {
    while (_i < text.length) {
      final c = text[_i];
      if (c == r'\' &&
          _i + 1 < text.length &&
          _escapable.contains(text[_i + 1])) {
        _buf.write(text[_i + 1]);
        _i += 2;
        continue;
      }
      if (c == '`' && _tryCode()) continue;
      if (c == '[' && _tryWikiLink()) continue;
      if (c == '#' && _tryTag()) continue;
      if ((c == '*' || c == '_') && _tryEmphasis()) continue;
      _buf.write(c);
      _i++;
    }
    _flush();
    return _out;
  }

  void _flush() {
    if (_buf.isEmpty) return;
    _out.add(TextInline(_buf.toString()));
    _buf.clear();
  }

  /// Handles a backtick run at the cursor. Always consumes input.
  bool _tryCode() {
    var run = 0;
    while (_i + run < text.length && text[_i + run] == '`') {
      run++;
    }
    final closer = '`' * run;
    var search = _i + run;
    while (search < text.length) {
      final at = text.indexOf(closer, search);
      if (at == -1) break;
      var end = at + run;
      if (end < text.length && text[end] == '`') {
        while (end < text.length && text[end] == '`') {
          end++;
        }
        search = end;
        continue;
      }
      _flush();
      var code = text.substring(_i + run, at);
      if (code.length > 2 && code.startsWith(' ') && code.endsWith(' ')) {
        code = code.substring(1, code.length - 1);
      }
      _out.add(CodeInline(code));
      _i = at + run;
      return true;
    }
    // No closing run: the backticks are literal text.
    _buf.write(closer);
    _i += run;
    return true;
  }

  bool _tryWikiLink() {
    final link = wikiLinkAt(text, _i);
    if (link == null) return false;
    _flush();
    _out.add(WikiLinkInline(target: link.target, alias: link.alias));
    _i = link.end;
    return true;
  }

  bool _tryTag() {
    final end = tagEndAt(text, _i);
    if (end == -1) return false;
    _flush();
    _out.add(TagInline(normalizeTag(text.substring(_i + 1, end))));
    _i = end;
    return true;
  }

  bool _tryEmphasis() {
    final c = text[_i];
    final isDouble = _i + 1 < text.length && text[_i + 1] == c;
    if (isDouble && _tryDelimited(c, 2)) return true;
    return _tryDelimited(c, 1);
  }

  /// Tries to parse `**bold**` / `*italic*` (or the underscore forms) that
  /// opens at the cursor. Returns false without consuming input on failure.
  bool _tryDelimited(String c, int n) {
    final open = _i;
    final contentStart = open + n;
    if (contentStart >= text.length || _isSpace(text[contentStart])) {
      return false;
    }
    if (c == '_' && open > 0 && _isWordChar(text[open - 1])) return false;
    final delim = c * n;
    var search = contentStart;
    while (search < text.length) {
      var at = text.indexOf(delim, search);
      if (at == -1) return false;
      if (n == 1) {
        // A lone delimiter must not be part of a longer run.
        var runEnd = at;
        while (runEnd < text.length && text[runEnd] == c) {
          runEnd++;
        }
        if (runEnd - at > 1) {
          search = runEnd;
          continue;
        }
      } else {
        // Prefer the last two characters of a longer run (`***x***`).
        while (at + n < text.length && text[at + n] == c) {
          at++;
        }
      }
      final closeEnd = at + n;
      final validContent = at > contentStart && !_isSpace(text[at - 1]);
      final validEdge =
          c != '_' || closeEnd >= text.length || !_isWordChar(text[closeEnd]);
      if (validContent && validEdge) {
        _flush();
        final inner = parseInlines(text.substring(contentStart, at));
        _out.add(n == 2 ? BoldInline(inner) : ItalicInline(inner));
        _i = closeEnd;
        return true;
      }
      search = at + n;
    }
    return false;
  }
}

bool _isSpace(String ch) => ch == ' ' || ch == '\t' || ch == '\n';

bool _isWordChar(String ch) {
  final c = ch.codeUnitAt(0);
  return (c >= 0x30 && c <= 0x39) ||
      (c >= 0x41 && c <= 0x5A) ||
      (c >= 0x61 && c <= 0x7A) ||
      c > 0x7F;
}
