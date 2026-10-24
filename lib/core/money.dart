/// Money utilities for PaidCheck.
///
/// All monetary values are stored as integer paisa (Rs 1,500.00 → 150000).
/// Never use floating point for money (§6).
library;

/// Parse a Pakistani Rupee amount string to integer paisa.
///
/// Handles formats: "1,500.00", "1500", "Rs 1,500", "Rs. 1500.00", "PKR 1,500".
/// Returns null if parsing fails or if more than one candidate amount is found.
int? parseAmountToPaisa(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;

  // Remove currency prefixes
  var cleaned = raw.trim();
  cleaned = cleaned.replaceAll(RegExp(r'^(?:Rs\.?|PKR)\s*', caseSensitive: false), '');
  cleaned = cleaned.trim();

  if (cleaned.isEmpty) return null;

  // Remove commas (thousand separators)
  cleaned = cleaned.replaceAll(',', '');

  // Match a single decimal number
  final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(cleaned);
  if (match == null) return null;

  final wholePart = int.tryParse(match.group(1)!);
  if (wholePart == null) return null;

  var decimalPart = 0;
  if (match.group(2) != null) {
    final decStr = match.group(2)!.padRight(2, '0');
    decimalPart = int.tryParse(decStr) ?? 0;
  }

  return wholePart * 100 + decimalPart;
}

/// Format paisa as a human-readable Rs string.
///
/// Example: 150000 → "Rs 1,500.00"
String formatPaisa(int paisa) {
  final isNegative = paisa < 0;
  final absPaisa = paisa.abs();
  final whole = absPaisa ~/ 100;
  final decimal = absPaisa % 100;

  // Format with Pakistani-style comma grouping (lakhs/crores)
  final wholeStr = _formatWithPakistaniCommas(whole);
  final sign = isNegative ? '-' : '';

  return '${sign}Rs $wholeStr.${decimal.toString().padLeft(2, '0')}';
}

/// Format a number with Pakistani comma grouping.
/// e.g., 1500000 → "15,00,000"
String _formatWithPakistaniCommas(int value) {
  if (value < 1000) return value.toString();

  final str = value.toString();
  final len = str.length;

  // Last 3 digits
  final last3 = str.substring(len - 3);
  final remaining = str.substring(0, len - 3);

  // Group remaining digits in pairs from right
  final buffer = StringBuffer();
  for (var i = 0; i < remaining.length; i++) {
    if (i > 0 && (remaining.length - i) % 2 == 0) {
      buffer.write(',');
    }
    buffer.write(remaining[i]);
  }

  return '$buffer,$last3';
}

/// Extract all candidate amounts from a text block.
///
/// Returns the list of parsed paisa values. §6.6: "Reject if more than one
/// candidate amount is found in the same field."
List<int> extractAmountsFromText(String text) {
  final results = <int>[];

  // Match patterns like "Rs 1,500.00", "Rs.1500", "PKR 2,000"
  final regex = RegExp(
    r'(?:Rs\.?\s*|PKR\s*)?(\d{1,3}(?:,\d{2,3})*(?:\.\d{1,2})?)',
    caseSensitive: false,
  );

  for (final match in regex.allMatches(text)) {
    final amount = parseAmountToPaisa(match.group(0));
    if (amount != null && amount > 0) {
      results.add(amount);
    }
  }

  // Deduplicate
  return results.toSet().toList();
}
