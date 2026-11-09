/// Reads one screenshot: OCR → extraction → hash (PRD §8.1, §8.2).
///
/// The recognised text lives only inside [read]; the result carries the
/// extracted fields and the image hash, nothing else.
library;

import 'dart:typed_data';

import 'image_hash.dart';
import 'notification_look.dart';
import 'ocr_engine.dart';
import 'receipt_extractor.dart';
import 'receipt_rows.dart';

class ScreenshotReading {
  final ReceiptExtraction extraction;
  final String imageSha256;

  /// The recognised text, only when the reader was built with
  /// `captureDebugText` (debug builds, to show on the review form). Null
  /// otherwise; never stored or logged.
  final String? debugText;

  /// The text matches one of the wallet notification rules: this is a screenshot of a notification,
  /// not a payment receipt, and it is not checked.
  final bool looksLikeNotification;

  const ScreenshotReading({
    required this.extraction,
    required this.imageSha256,
    this.debugText,
    this.looksLikeNotification = false,
  });

  @override
  String toString() => 'ScreenshotReading(redacted)';
}

class ScreenshotReader {
  final OcrEngine _ocr;
  final ReceiptExtractor _extractor;
  final bool _captureDebugText;
  final NotificationLook? _look;

  const ScreenshotReader({
    required this._ocr,
    required this._extractor,
    this._captureDebugText = false,
    NotificationLook? notificationLook,
  }) : _look = notificationLook;

  /// Never throws for an unreadable image: OCR failure comes back as an
  /// extraction with `ocrFailed` set, and the person gets the review form.
  Future<ScreenshotReading> read(Uint8List imageBytes) async {
    final sha = await imageSha256(imageBytes);
    List<String>? lines;
    try {
      lines = rebuildRows(await _ocr.recogniseLines(imageBytes));
      return ScreenshotReading(
        extraction: _extractor.extract(lines),
        imageSha256: sha,
        debugText: _captureDebugText ? lines.join('\n') : null,
        looksLikeNotification: _look?.matches(lines.join(' ')) ?? false,
      );
    } catch (e) {
      // Not logged: an engine error message could contain recognised text.
      // Debug builds still get the text and the error type (never its message).
      return ScreenshotReading(
        extraction: const ReceiptExtraction.failed(),
        imageSha256: sha,
        debugText: _captureDebugText
            ? '[${lines == null ? 'OCR' : 'extractor'} failed: ${e.runtimeType}]\n${lines?.join('\n') ?? ''}'
            : null,
      );
    }
  }
}
