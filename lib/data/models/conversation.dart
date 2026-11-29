import '../../core/utils/formatters.dart';
import 'message.dart';

class Conversation {
  const Conversation({
    required this.id,
    required this.title,
    required this.personaId,
    required this.createdAt,
    required this.updatedAt,
    this.pinned = false,
    this.messages = const [],
    this.documentId,
    this.documentTitle,
  });

  final String id;
  final String title;
  final String personaId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool pinned;
  final List<ChatMessage> messages;

  /// When set, answers are grounded in this document (or kAllDocuments).
  final String? documentId;
  final String? documentTitle;

  bool get isGrounded => documentId != null;

  String get preview {
    if (messages.isEmpty) return 'No messages yet';
    final text = messages.last.content.replaceAll(RegExp(r'\s+'), ' ').trim();
    return text.length > 140 ? '${text.substring(0, 140)}...' : text;
  }

  Conversation copyWith({
    String? title,
    bool? pinned,
    DateTime? updatedAt,
    List<ChatMessage>? messages,
  }) {
    return Conversation(
      id: id,
      title: title ?? this.title,
      personaId: personaId,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      pinned: pinned ?? this.pinned,
      messages: messages ?? this.messages,
      documentId: documentId,
      documentTitle: documentTitle,
    );
  }

  String toMarkdown(String personaName) {
    final b = StringBuffer()
      ..writeln('# $title')
      ..writeln()
      ..writeln('_Mode: $personaName - ${formatFullDate(updatedAt)}_');
    if (documentTitle != null) {
      b.writeln('_Grounded in: ${documentTitle}_');
    }
    b.writeln();
    for (final m in messages) {
      b.writeln(m.isUser ? '## You' : '## Mentis');
      b.writeln();
      b.writeln(m.content);
      if (m.hasAttachment) {
        b.writeln();
        b.writeln('_Attached: ${m.attachmentName}_');
      }
      if (m.citations.isNotEmpty) {
        b.writeln();
        b.writeln('**Sources**');
        for (final c in m.citations) {
          b.writeln('- [${c.label}] ${c.docTitle}, page ${c.page}');
        }
      }
      b.writeln();
    }
    return b.toString();
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'personaId': personaId,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'pinned': pinned,
        'messages': messages.map((m) => m.toJson()).toList(),
        if (documentId != null) 'documentId': documentId,
        if (documentTitle != null) 'documentTitle': documentTitle,
      };

  factory Conversation.fromJson(Map<String, dynamic> json) {
    final rawMessages = (json['messages'] as List?) ?? const [];
    return Conversation(
      id: json['id'] as String,
      title: (json['title'] as String?) ?? 'Conversation',
      personaId: (json['personaId'] as String?) ?? 'mentis',
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse((json['updatedAt'] as String?) ?? '') ?? DateTime.now(),
      pinned: (json['pinned'] as bool?) ?? false,
      messages: [
        for (final m in rawMessages)
          if (m is Map) ChatMessage.fromJson(Map<String, dynamic>.from(m)),
      ],
      documentId: json['documentId'] as String?,
      documentTitle: json['documentTitle'] as String?,
    );
  }
}
