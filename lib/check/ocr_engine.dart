/// On-device OCR as the rest of the app sees it (PRD §8.2). An interface so
/// extraction and the check flow are testable without ML Kit or Android.
library;

import 'dart:typed_data';

abstract interface class OcrEngine {
  /// Recognised text lines in reading order. The image is processed on this
  /// phone only and is not kept; the caller discards the lines after
  /// extraction (PRD §12.2).
  ///
  /// Throws if recognition fails.
  Future<List<String>> recogniseLines(Uint8List imageBytes);
}
