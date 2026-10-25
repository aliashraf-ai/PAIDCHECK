/// Money utilities for PaidCheck.
///
/// All monetary values are stored as integer paisa (Rs 1,500.00 → 150000).
/// Never use floating point for money (§6).
library;

/// An amount with optional thousands grouping and up to two decimals.
///
/// Commas must be real thousands separators: western (1,500,000) or
/// Pakistani lakh style (15,00,000). Anything else, such as "15,00", could be
/// a decimal comma and is rejected rather than guessed (PRD §0.8).
final _amountPattern = RegExp(
  r'^((?:\d{1,3}(?:,\d{3})+)|(?:\d{1,2}(?:,\d{2})+,\d{3})|\d+)(?:\.(\d{1,2}))?$',
);

/// Parse a Pakistani Rupee amount string to integer paisa.
///
/// Handles "1,500.00", "1500", "Rs 1,500", "Rs. 1500.00", "PKR 1,500".
/// Returns null when the text is not exactly one well-formed amount: empty,
/// more than two decimals, misplaced commas, stray characters, negatives.
/// A literal zero parses to 0; callers that need a real payment must check
/// `> 0`.
int? parseAmountToPaisa(String? raw) {
  if (raw == null) return null;

  final cleaned = raw
      .trim()
      .replaceFirst(RegExp(r'^(?:Rs\.?|PKR)\s*', caseSensitive: false), '')
      .trim();
  if (cleaned.isEmpty) return null;

  final match = _amountPattern.firstMatch(cleaned);
  if (match == null) return null;

  final whole = int.tryParse(match.group(1)!.replaceAll(',', ''));
  if (whole == null) return null;

  final decimal = match.group(2);
  final paisa = decimal == null ? 0 : int.parse(decimal.padRight(2, '0'));
  return whole * 100 + paisa;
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
