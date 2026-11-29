import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/models/conversation.dart';
import 'formatters.dart';

/// Writes the conversations to a Markdown file in the temp directory and
/// opens the Android share sheet. Throws on failure so the caller can
/// show an error state.
Future<void> shareConversations(
  List<Conversation> conversations, {
  required String Function(String personaId) personaName,
  required String fileName,
}) async {
  final buffer = StringBuffer();
  for (final c in conversations) {
    buffer.writeln(c.toMarkdown(personaName(c.personaId)));
    buffer.writeln('\n---\n');
  }
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/${fileSafeName(fileName)}.md');
  await file.writeAsString(buffer.toString());
  await Share.shareXFiles(
    [XFile(file.path, mimeType: 'text/markdown')],
    subject: 'Mentis AI - $fileName',
  );
}
