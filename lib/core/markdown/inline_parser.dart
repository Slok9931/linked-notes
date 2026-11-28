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
}
