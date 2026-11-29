import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/progress.dart';
import '../../data/models/document.dart';
import '../../data/services/pdf_service.dart';
import '../../providers/workspace_providers.dart';

const int _maxPdfBytes = 30 * 1024 * 1024;

void _toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Lets the user pick a PDF, extracts its text on-device and adds it to the
/// library. Opens the document afterwards.
Future<void> importPdf(BuildContext context, WidgetRef ref) async {
  FilePickerResult? result;
  try {
    result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
      withData: true,
    );
  } catch (_) {
    if (context.mounted) _toast(context, 'Could not open the file picker.');
    return;
  }
  if (result == null || result.files.isEmpty) return;
  final file = result.files.first;
  final bytes = file.bytes;
  if (!context.mounted) return;
  if (bytes == null) {
    _toast(context, 'Could not read that file.');
    return;
  }
  if (bytes.length > _maxPdfBytes) {
    _toast(context, 'That PDF is larger than 30 MB. Please choose a smaller file.');
    return;
  }

  final DocumentRecord? doc = await runWithProgress<DocumentRecord>(
    context,
    'Reading ${file.name}...',
    () async {
      final pages = await PdfService.extractPages(bytes);
      return ref.read(documentsProvider.notifier).add(file.name, pages);
    },
  );
  if (doc != null && context.mounted) {
    _toast(context, 'Added "${doc.title}" (${doc.pageCount} pages).');
    context.push('/document/${doc.id}');
  }
}
