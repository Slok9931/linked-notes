import 'dart:convert';

/// Result of splitting a markdown file into front matter and body.
class FrontMatterDocument {
  const FrontMatterDocument(this.data, this.body);

  /// Parsed values: `String`, `bool` or `List<String>`.
  final Map<String, Object> data;
  final String body;
}

/// Serialises [data] as a `---` delimited YAML-style header followed by
/// [body]. Strings are JSON-quoted, which is valid YAML.
String writeFrontMatter(Map<String, Object> data, String body) {
  final out = StringBuffer('---\n');
  for (final entry in data.entries) {
    out.writeln('${entry.key}: ${_encodeValue(entry.value)}');
  }
  out
    ..write('---\n\n')
    ..write(body);
  return out.toString();
}

String _encodeValue(Object value) {
  if (value is bool) return value ? 'true' : 'false';
  if (value is List) {
    return '[${value.map((e) => jsonEncode(e.toString())).join(', ')}]';
  }
  return jsonEncode(value.toString());
}

/// Splits [content] into front matter and body.
///
/// Understands the subset written by [writeFrontMatter] plus common
/// hand-written variants: plain scalars, quoted strings, `[a, b]` flow
/// lists and `- item` block lists. Content without a header is returned
/// unchanged with empty data.
FrontMatterDocument parseFrontMatter(String content) {
  final text = content.replaceAll('\r\n', '\n');
  if (!text.startsWith('---\n')) return FrontMatterDocument(const {}, text);
  final lines = text.split('\n');
  var closing = -1;
  for (var i = 1; i < lines.length; i++) {
    if (lines[i].trimRight() == '---') {
      closing = i;
      break;
    }
  }
  if (closing == -1) return FrontMatterDocument(const {}, text);

  final data = <String, Object>{};
  String? listKey;
  for (var i = 1; i < closing; i++) {
    final line = lines[i];
    if (line.trim().isEmpty || line.trimLeft().startsWith('#')) continue;
    final item = RegExp(r'^\s+-\s+(.*)$').firstMatch(line);
    if (item != null && listKey != null) {
      final list = data[listKey]! as List<String>;
      list.add(_decodeScalar(item.group(1)!));
      continue;
    }
    final colon = line.indexOf(':');
    if (colon <= 0) continue;
    final key = line.substring(0, colon).trim();
    final raw = line.substring(colon + 1).trim();
    listKey = null;
    if (raw.isEmpty) {
      data[key] = <String>[];
      listKey = key;
    } else if (raw.startsWith('[') && raw.endsWith(']')) {
      data[key] = _splitFlowList(raw.substring(1, raw.length - 1));
    } else if (raw == 'true' || raw == 'false') {
      data[key] = raw == 'true';
    } else {
      data[key] = _decodeScalar(raw);
    }
  }

  var body = lines.sublist(closing + 1).join('\n');
  if (body.startsWith('\n')) body = body.substring(1);
  return FrontMatterDocument(data, body);
}

String _decodeScalar(String raw) {
  final v = raw.trim();
  if (v.length >= 2 && v.startsWith('"') && v.endsWith('"')) {
    try {
      final decoded = jsonDecode(v);
      if (decoded is String) return decoded;
    } on FormatException {
      return v.substring(1, v.length - 1);
    }
  }
  if (v.length >= 2 && v.startsWith("'") && v.endsWith("'")) {
    return v.substring(1, v.length - 1).replaceAll("''", "'");
  }
  return v;
}

List<String> _splitFlowList(String inner) {
  final items = <String>[];
  final buf = StringBuffer();
  String? quote;
  for (var i = 0; i < inner.length; i++) {
    final ch = inner[i];
    if (quote != null) {
      buf.write(ch);
      if (ch == r'\' && quote == '"' && i + 1 < inner.length) {
        buf.write(inner[++i]);
      } else if (ch == quote) {
        quote = null;
      }
    } else if (ch == '"' || ch == "'") {
      quote = ch;
      buf.write(ch);
    } else if (ch == ',') {
      items.add(_decodeScalar(buf.toString()));
      buf.clear();
    } else {
      buf.write(ch);
    }
  }
  final last = buf.toString().trim();
  if (last.isNotEmpty) items.add(_decodeScalar(last));
  return items.where((e) => e.isNotEmpty).toList();
}
