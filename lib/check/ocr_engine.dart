/// On-device OCR as the rest of the app sees it (PRD §8.2). An interface so
/// extraction and the check flow are testable without ML Kit or Android.
library;

import 'dart:typed_data';

/// One recognised line of text, with where it sits on the image when the engine
/// knows. Positions are in image pixels, y growing downward. The text is only
/// ever held until extraction has run (PRD §12.2); `toString` is redacted.
class OcrLine {
  final String text;
  final double? left;
  final double? top;
  final double? right;
  final double? bottom;

  const OcrLine(this.text, {this.left, this.top, this.right, this.bottom});

  /// True when all four edges are known (and the box is not empty).
  bool get hasBox =>
      left != null && top != null && right != null && bottom != null && bottom! > top!;

  @override
  String toString() => 'OcrLine(redacted)';
}

abstract interface class OcrEngine {
  /// Recognised text lines. The order is the engine's own: ML Kit lists a
  /// two-column receipt as all the labels, then all the values, so a consumer
  /// that needs rows must use the boxes (see `receipt_rows.dart`). The image is
  /// processed on this phone only and is not kept; the caller discards the
  /// lines after extraction (PRD §12.2).
  ///
  /// Throws if recognition fails.
  Future<List<OcrLine>> recogniseLines(Uint8List imageBytes);
}
