import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../../core/utils/text_utils.dart';

class PdfException implements Exception {
  PdfException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Extracts selectable text from a PDF, page by page, on a background isolate.
/// Scanned (image-only) PDFs contain no text layer and are rejected: OCR is
/// not part of this MVP.
class PdfService {
  const PdfService._();

  static Future<List<String>> extractPages(Uint8List bytes) async {
    List<String> raw;
    try {
      raw = await compute(_extractRaw, bytes);
    } catch (_) {
      throw PdfException(
        'Could not read this PDF. It may be corrupted or password-protected.',
      );
    }
    final pages = raw.map(cleanPageText).toList();
    final chars = pages.fold<int>(0, (sum, p) => sum + p.length);
    if (pages.isEmpty) {
      throw PdfException('This PDF has no pages.');
    }
    if (chars < 80) {
      throw PdfException(
        'No selectable text found. This looks like a scanned PDF; OCR is not supported in this version.',
      );
    }
    return pages;
  }
}

List<String> _extractRaw(Uint8List bytes) {
  final document = PdfDocument(inputBytes: bytes);
  try {
    final extractor = PdfTextExtractor(document);
    final count = document.pages.count;
    final out = <String>[];
    for (var i = 0; i < count; i++) {
      out.add(extractor.extractText(startPageIndex: i, endPageIndex: i));
    }
    return out;
  } finally {
    document.dispose();
  }
}
