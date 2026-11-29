import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'formatters.dart';

/// Writes [content] to a temp .md file and opens the Android share sheet.
/// Throws on failure so the caller can show an error.
Future<void> shareMarkdownFile(String content, String fileName) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/${fileSafeName(fileName)}.md');
  await file.writeAsString(content);
  await Share.shareXFiles(
    [XFile(file.path, mimeType: 'text/markdown')],
    subject: 'Mentis AI - $fileName',
  );
}
