import 'dart:convert';

final RegExp _splitter = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

const Set<String> _stopWords = {
  'a', 'an', 'the', 'and', 'or', 'of', 'to', 'in', 'on', 'for', 'with', 'is',
  'are', 'was', 'were', 'be', 'been', 'it', 'this', 'that', 'these', 'those',
  'as', 'at', 'by', 'from', 'which', 'what', 'who', 'how', 'why', 'when',
  'where', 'do', 'does', 'did', 'can', 'could', 'should', 'would', 'about',
  'into', 'than', 'then', 'there', 'their', 'its', 'we', 'our', 'you', 'your',
  'me', 'my', 'not', 'no', 'but', 'if', 'so', 'such', 'also', 'have', 'has',
  'had', 'tell', 'explain', 'please',
};

String _stem(String w) {
  if (w.length > 5 && w.endsWith('ing')) return w.substring(0, w.length - 3);
  if (w.length > 4 && w.endsWith('ed')) return w.substring(0, w.length - 2);
  if (w.length > 4 && w.endsWith('es')) return w.substring(0, w.length - 2);
  if (w.length > 3 && w.endsWith('s') && !w.endsWith('ss')) {
    return w.substring(0, w.length - 1);
  }
  return w;
}

/// Lower-cases, splits on non letters/digits, drops stop words, light stemming.
List<String> tokenize(String text) {
  final out = <String>[];
  for (final raw in text.toLowerCase().split(_splitter)) {
    if (raw.length < 2 || _stopWords.contains(raw)) continue;
    out.add(_stem(raw));
  }
  return out;
}

/// Normalises raw PDF text: re-joins hyphenated line breaks, collapses
/// whitespace and keeps blank lines as paragraph breaks.
String cleanPageText(String raw) {
  var t = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  t = t.replaceAllMapped(
    RegExp(r'(\w)-\n(\w)'),
    (m) => '${m[1]}${m[2]}',
  );
  t = t.replaceAll(RegExp(r'[ \t]+'), ' ');
  t = t.replaceAll(RegExp(r'\n{2,}'), '\u0000');
  t = t.replaceAll('\n', ' ');
  t = t.replaceAll('\u0000', '\n\n');
  return t.trim();
}

/// Pulls the first JSON array/object out of a model reply (handles ``` fences
/// and surrounding prose). Throws [FormatException] when none is found.
dynamic extractJson(String text) {
  var s = text.trim();
  s = s.replaceAll(RegExp(r'^```(?:json)?\s*', caseSensitive: false), '');
  s = s.replaceAll(RegExp(r'\s*```$'), '');
  final a = s.indexOf('[');
  final o = s.indexOf('{');
  int start;
  if (a < 0 && o < 0) {
    throw const FormatException('No JSON found');
  } else if (a < 0) {
    start = o;
  } else if (o < 0) {
    start = a;
  } else {
    start = a < o ? a : o;
  }
  final close = s[start] == '[' ? ']' : '}';
  final end = s.lastIndexOf(close);
  if (end <= start) throw const FormatException('Unterminated JSON');
  return jsonDecode(s.substring(start, end + 1));
}

String snippet(String text, int max) {
  final t = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  return t.length <= max ? t : '${t.substring(0, max).trim()}...';
}
