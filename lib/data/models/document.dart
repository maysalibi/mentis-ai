import '../services/chunker.dart';

/// Special document id meaning "search the whole library".
const String kAllDocuments = '*';

class DocumentRecord {
  const DocumentRecord({
    required this.id,
    required this.title,
    required this.fileName,
    required this.pageCount,
    required this.wordCount,
    required this.addedAt,
    this.summary,
    this.summaryAt,
    this.summaryNote,
  });

  final String id;
  final String title;
  final String fileName;
  final int pageCount;
  final int wordCount;
  final DateTime addedAt;
  final String? summary;
  final DateTime? summaryAt;
  final String? summaryNote;

  bool get hasSummary => summary != null && summary!.trim().isNotEmpty;

  DocumentRecord copyWith({
    String? title,
    String? summary,
    DateTime? summaryAt,
    String? summaryNote,
  }) {
    return DocumentRecord(
      id: id,
      title: title ?? this.title,
      fileName: fileName,
      pageCount: pageCount,
      wordCount: wordCount,
      addedAt: addedAt,
      summary: summary ?? this.summary,
      summaryAt: summaryAt ?? this.summaryAt,
      summaryNote: summary != null ? summaryNote : this.summaryNote,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'fileName': fileName,
        'pageCount': pageCount,
        'wordCount': wordCount,
        'addedAt': addedAt.toIso8601String(),
        if (summary != null) 'summary': summary,
        if (summaryAt != null) 'summaryAt': summaryAt!.toIso8601String(),
        if (summaryNote != null) 'summaryNote': summaryNote,
      };

  factory DocumentRecord.fromJson(Map<String, dynamic> json) => DocumentRecord(
        id: json['id'] as String,
        title: (json['title'] as String?) ?? 'Untitled document',
        fileName: (json['fileName'] as String?) ?? 'document.pdf',
        pageCount: (json['pageCount'] as num?)?.toInt() ?? 0,
        wordCount: (json['wordCount'] as num?)?.toInt() ?? 0,
        addedAt: DateTime.tryParse((json['addedAt'] as String?) ?? '') ??
            DateTime.now(),
        summary: json['summary'] as String?,
        summaryAt: DateTime.tryParse((json['summaryAt'] as String?) ?? ''),
        summaryNote: json['summaryNote'] as String?,
      );
}

/// The extracted text of a document, page by page (index 0 = page 1).
class DocumentContent {
  DocumentContent(this.docId, this.pages);

  final String docId;
  final List<String> pages;

  late final List<TextChunk> chunks = chunkPages(docId, pages);
}
