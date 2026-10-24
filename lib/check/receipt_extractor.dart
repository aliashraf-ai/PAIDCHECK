/// Receipt field extractor (§8.3).
///
/// Uses receipt_rules.json to extract fields from OCR text.
/// Implementation deferred to M4.
library;

import '../core/models/models.dart';

/// Extracts structured fields from OCR text using receipt rules.
class ReceiptExtractor {
  /// Extract fields from recognised text.
  ///
  /// Per §8.3: if multiple TID-like values are found, leave TID null.
  /// Every field is nullable; never guess.
  ReceiptFields extract(String ocrText) {
    // TODO: Implement in M4 with receipt_rules.json.
    return const ReceiptFields();
  }
}
