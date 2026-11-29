/// Passed as GoRouter `extra` when opening a brand-new chat.
class ChatLaunch {
  const ChatLaunch({
    this.personaId,
    this.initialText,
    this.documentId,
    this.documentTitle,
  });

  final String? personaId;
  final String? initialText;

  /// Ground the chat in this document (or kAllDocuments for the library).
  final String? documentId;
  final String? documentTitle;
}
