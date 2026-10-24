/// OCR service — ML Kit Text Recognition wrapper (§8.2).
///
/// On-device, bundled Latin model. Target ≤ 1.5s on mid-range device.
/// Implementation deferred to M4.
library;

/// Wrapper around ML Kit Text Recognition for receipt OCR.
class OcrService {
  /// Recognise text from image bytes.
  ///
  /// Returns recognised text blocks with line order.
  /// Full OCR text is discarded after extraction; only extracted fields persist (§12.2).
  Future<String> recogniseFromBytes(List<int> imageBytes) async {
    // TODO: Implement in M4 with google_mlkit_text_recognition.
    return '';
  }

  /// Recognise text from image file path.
  Future<String> recogniseFromPath(String imagePath) async {
    // TODO: Implement in M4 with google_mlkit_text_recognition.
    return '';
  }
}
