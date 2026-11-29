/// A source passage an answer relied on. `label` is the S-number the model
/// used in its reply (e.g. "S2").
class Citation {
  const Citation({
    required this.label,
    required this.docId,
    required this.docTitle,
    required this.page,
    required this.excerpt,
  });

  final String label;
  final String docId;
  final String docTitle;
  final int page;
  final String excerpt;

  Map<String, dynamic> toJson() => {
        'label': label,
        'docId': docId,
        'docTitle': docTitle,
        'page': page,
        'excerpt': excerpt,
      };

  factory Citation.fromJson(Map<String, dynamic> json) => Citation(
        label: (json['label'] as String?) ?? 'S?',
        docId: (json['docId'] as String?) ?? '',
        docTitle: (json['docTitle'] as String?) ?? 'Document',
        page: (json['page'] as num?)?.toInt() ?? 1,
        excerpt: (json['excerpt'] as String?) ?? '',
      );
}
