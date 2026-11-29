import 'dart:math' as math;

import '../../core/utils/text_utils.dart';
import '../models/document.dart';
import 'chunker.dart';
import 'workspace_storage.dart';

class DocSource {
  const DocSource(this.record, this.content);

  final DocumentRecord record;
  final DocumentContent content;
}

class RetrievalHit {
  const RetrievalHit({
    required this.chunk,
    required this.docTitle,
    required this.score,
  });

  final TextChunk chunk;
  final String docTitle;
  final double score;
}

class RetrievalResult {
  const RetrievalResult({required this.hits, required this.sampled});

  final List<RetrievalHit> hits;

  /// True when no passage matched the query's keywords and evenly spaced
  /// passages were returned instead.
  final bool sampled;
}

class _Entry {
  _Entry(this.chunk, this.title);

  final TextChunk chunk;
  final String title;
}

/// Local keyword retrieval using BM25 over page-aware chunks.
/// This is lexical matching, NOT semantic vector search. A server-side
/// embedding index (pgvector) is the planned replacement.
class RetrievalService {
  RetrievalService(this._storage);

  final WorkspaceStorage _storage;

  Future<List<DocSource>> loadSources(
    List<DocumentRecord> documents,
    String documentId,
  ) async {
    final selected = documentId == kAllDocuments
        ? documents
        : documents.where((d) => d.id == documentId).toList();
    final out = <DocSource>[];
    for (final d in selected) {
      final content = await _storage.loadContent(d.id);
      if (content != null) out.add(DocSource(d, content));
    }
    return out;
  }

  Future<RetrievalResult> search({
    required List<DocumentRecord> documents,
    required String documentId,
    required String query,
    int k = 8,
  }) async {
    final sources = await loadSources(documents, documentId);
    return rank(sources, query, k: k);
  }

  static RetrievalResult rank(List<DocSource> sources, String query, {int k = 8}) {
    final entries = <_Entry>[];
    for (final s in sources) {
      for (final c in s.content.chunks) {
        entries.add(_Entry(c, s.record.title));
      }
    }
    if (entries.isEmpty) return const RetrievalResult(hits: [], sampled: false);

    final q = tokenize(query).toSet().toList();
    if (q.isNotEmpty) {
      const k1 = 1.5;
      const b = 0.75;
      final n = entries.length;
      var totalLen = 0;
      for (final e in entries) {
        totalLen += e.chunk.tokens.length;
      }
      final avg = totalLen == 0 ? 1.0 : totalLen / n;
      final df = <String, int>{};
      for (final t in q) {
        var c = 0;
        for (final e in entries) {
          if (e.chunk.termFreq.containsKey(t)) c++;
        }
        df[t] = c;
      }
      final scored = <RetrievalHit>[];
      for (final e in entries) {
        final len = e.chunk.tokens.length;
        var score = 0.0;
        for (final t in q) {
          final tf = e.chunk.termFreq[t] ?? 0;
          if (tf == 0) continue;
          final d = df[t] ?? 0;
          final idf = math.log(1 + (n - d + 0.5) / (d + 0.5));
          score += idf * (tf * (k1 + 1)) / (tf + k1 * (1 - b + b * len / avg));
        }
        if (score > 0) {
          scored.add(RetrievalHit(chunk: e.chunk, docTitle: e.title, score: score));
        }
      }
      if (scored.isNotEmpty) {
        scored.sort((a, c) => c.score.compareTo(a.score));
        return RetrievalResult(hits: scored.take(k).toList(), sampled: false);
      }
    }

    final count = k < entries.length ? k : entries.length;
    final picked = <RetrievalHit>[];
    for (var i = 0; i < count; i++) {
      final e = entries[(i * entries.length / count).floor()];
      picked.add(RetrievalHit(chunk: e.chunk, docTitle: e.title, score: 0));
    }
    return RetrievalResult(hits: picked, sampled: true);
  }
}
