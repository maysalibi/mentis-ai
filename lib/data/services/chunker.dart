import '../../core/utils/text_utils.dart';

/// A page-aware passage of a document. Chunks never cross page boundaries,
/// so every retrieved passage maps to exactly one page number.
class TextChunk {
  TextChunk({
    required this.docId,
    required this.page,
    required this.index,
    required this.text,
  });

  final String docId;
  final int page; // 1-based
  final int index;
  final String text;

  late final List<String> tokens = tokenize(text);

  late final Map<String, int> termFreq = _count(tokens);

  static Map<String, int> _count(List<String> tokens) {
    final m = <String, int>{};
    for (final t in tokens) {
      m[t] = (m[t] ?? 0) + 1;
    }
    return m;
  }
}

/// Splits each page into overlapping windows of roughly [words] words.
List<TextChunk> chunkPages(
  String docId,
  List<String> pages, {
  int words = 140,
  int stride = 110,
}) {
  final chunks = <TextChunk>[];
  var index = 0;
  for (var p = 0; p < pages.length; p++) {
    final tokens =
        pages[p].split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (tokens.isEmpty) continue;
    var start = 0;
    while (start < tokens.length) {
      final end = start + words < tokens.length ? start + words : tokens.length;
      chunks.add(TextChunk(
        docId: docId,
        page: p + 1,
        index: index++,
        text: tokens.sublist(start, end).join(' '),
      ));
      if (end >= tokens.length) break;
      start += stride;
    }
  }
  return chunks;
}
