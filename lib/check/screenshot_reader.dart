/// Reads one screenshot: OCR → extraction → hash (PRD §8.1, §8.2).
///
/// The recognised text lives only inside [read]; the result carries the
/// extracted fields and the image hash, nothing else.
library;

import 'dart:typed_data';

import 'image_hash.dart';
import 'ocr_engine.dart';
import 'receipt_extractor.dart';

class ScreenshotReading {
  final ReceiptExtraction extraction;
  final String imageSha256;

  const ScreenshotReading({required this.extraction, required this.imageSha256});

  @override
  String toString() => 'ScreenshotReading(redacted)';
}

class ScreenshotReader {
  final OcrEngine _ocr;
  final ReceiptExtractor _extractor;

  const ScreenshotReader({required this._ocr, required this._extractor});

  /// Never throws for an unreadable image: OCR failure comes back as an
  /// extraction with `ocrFailed` set, and the person gets the review form.
  Future<ScreenshotReading> read(Uint8List imageBytes) async {
    final sha = await imageSha256(imageBytes);
    try {
      final lines = await _ocr.recogniseLines(imageBytes);
      return ScreenshotReading(extraction: _extractor.extract(lines), imageSha256: sha);
    } catch (_) {
      // Not logged: an engine error message could contain recognised text.
      return ScreenshotReading(extraction: const ReceiptExtraction.failed(), imageSha256: sha);
    }
  }
}
