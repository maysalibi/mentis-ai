import 'package:flutter/material.dart';

import '../../core/utils/formatters.dart';

enum KnowledgeType { insight, note, concept, finding }

extension KnowledgeTypeX on KnowledgeType {
  String get label {
    switch (this) {
      case KnowledgeType.insight:
        return 'Insight';
      case KnowledgeType.note:
        return 'Note';
      case KnowledgeType.concept:
        return 'Concept';
      case KnowledgeType.finding:
        return 'Finding';
    }
  }

  IconData get icon {
    switch (this) {
      case KnowledgeType.insight:
        return Icons.lightbulb_outline;
      case KnowledgeType.note:
        return Icons.edit_note;
      case KnowledgeType.concept:
        return Icons.account_tree_outlined;
      case KnowledgeType.finding:
        return Icons.science_outlined;
    }
  }
}

class KnowledgeItem {
  const KnowledgeItem({
    required this.id,
    required this.type,
    required this.title,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
    this.docId,
    this.docTitle,
    this.page,
    this.tags = const [],
  });

  final String id;
  final KnowledgeType type;
  final String title;
  final String content;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? docId;
  final String? docTitle;
  final int? page;
  final List<String> tags;

  String get sourceLabel {
    if (docTitle == null) return '';
    return page == null ? docTitle! : '$docTitle - p. $page';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'title': title,
        'content': content,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        if (docId != null) 'docId': docId,
        if (docTitle != null) 'docTitle': docTitle,
        if (page != null) 'page': page,
        'tags': tags,
      };

  factory KnowledgeItem.fromJson(Map<String, dynamic> json) => KnowledgeItem(
        id: json['id'] as String,
        type: KnowledgeType.values.firstWhere(
          (t) => t.name == json['type'],
          orElse: () => KnowledgeType.note,
        ),
        title: (json['title'] as String?) ?? 'Untitled',
        content: (json['content'] as String?) ?? '',
        createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
            DateTime.now(),
        updatedAt: DateTime.tryParse((json['updatedAt'] as String?) ?? '') ??
            DateTime.now(),
        docId: json['docId'] as String?,
        docTitle: json['docTitle'] as String?,
        page: (json['page'] as num?)?.toInt(),
        tags: [for (final t in (json['tags'] as List?) ?? const []) t.toString()],
      );
}

String knowledgeToMarkdown(List<KnowledgeItem> items) {
  final b = StringBuffer('# Mentis AI - Knowledge Library\n\n');
  for (final i in items) {
    b.writeln('## ${i.title}');
    b.writeln('_${i.type.label} - ${formatFullDate(i.updatedAt)}_');
    if (i.sourceLabel.isNotEmpty) b.writeln('_Source: ${i.sourceLabel}_');
    if (i.tags.isNotEmpty) b.writeln('Tags: ${i.tags.join(', ')}');
    b.writeln();
    b.writeln(i.content);
    b.writeln('\n---\n');
  }
  return b.toString();
}
