import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../data/models/chat_launch.dart';

/// Opens a brand-new chat. The conversation is only persisted once the
/// first message is sent, so abandoned chats never clutter the history.
/// Pass [documentId] (or kAllDocuments) for a document-grounded chat.
void startChat(
  BuildContext context, {
  String personaId = 'mentis',
  String? text,
  String? documentId,
  String? documentTitle,
}) {
  final id = const Uuid().v4();
  context.push(
    '/chat/$id',
    extra: ChatLaunch(
      personaId: personaId,
      initialText: text,
      documentId: documentId,
      documentTitle: documentTitle,
    ),
  );
}
