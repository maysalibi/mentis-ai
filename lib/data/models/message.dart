import 'citation.dart';

enum MessageRole { user, assistant }

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
    this.attachmentName,
    this.attachmentText,
    this.citations = const [],
    this.grounded = false,
  });

  final String id;
  final MessageRole role;
  final String content;
  final DateTime createdAt;
  final String? attachmentName;
  final String? attachmentText;

  /// Source passages this answer cited (document-grounded chats only).
  final List<Citation> citations;

  /// True when the answer was produced from retrieved document excerpts.
  final bool grounded;

  bool get isUser => role == MessageRole.user;

  bool get hasAttachment => attachmentName != null;

  /// The text actually sent to the model, including any attached file.
  String get apiText {
    final attached = attachmentText;
    if (attached == null || attached.isEmpty) return content;
    final name = attachmentName ?? 'file';
    return '$content\n\n--- Attached file: $name ---\n$attached\n--- End of file ---';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'role': role.name,
        'content': content,
        'createdAt': createdAt.toIso8601String(),
        if (attachmentName != null) 'attachmentName': attachmentName,
        if (attachmentText != null) 'attachmentText': attachmentText,
        if (citations.isNotEmpty) 'citations': citations.map((c) => c.toJson()).toList(),
        if (grounded) 'grounded': true,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final rawCitations = (json['citations'] as List?) ?? const [];
    return ChatMessage(
      id: json['id'] as String,
      role: json['role'] == 'user' ? MessageRole.user : MessageRole.assistant,
      content: (json['content'] as String?) ?? '',
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ?? DateTime.now(),
      attachmentName: json['attachmentName'] as String?,
      attachmentText: json['attachmentText'] as String?,
      citations: [
        for (final c in rawCitations)
          if (c is Map) Citation.fromJson(Map<String, dynamic>.from(c)),
      ],
      grounded: (json['grounded'] as bool?) ?? false,
    );
  }
}
