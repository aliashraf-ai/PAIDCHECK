/// Name and identifier normalisation for PaidCheck (§6.6).
///
/// Shared by both ledger (notification) and receipt (OCR) paths.
library;

/// Characters that indicate masking in names.
final _maskChars = RegExp(r'[*•]+|x{2,}', caseSensitive: false);

/// Normalise a transaction ID (§6.6).
///
/// Uppercase, strip spaces, hyphens and leading/trailing punctuation.
/// No O→0 substitution.
String? normaliseTid(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;

  var result = raw.trim().toUpperCase();

  // Strip spaces and hyphens
  result = result.replaceAll(RegExp(r'[\s\-]'), '');

  // Strip leading/trailing punctuation
  result = result.replaceAll(RegExp(r'^[^\w]+'), '');
  result = result.replaceAll(RegExp(r'[^\w]+$'), '');

  return result.isEmpty ? null : result;
}

/// Normalise a name (§6.6).
///
/// Trim, collapse internal whitespace to one space, case-fold.
/// No fuzzy matching, no removal of titles/initials.
String? normaliseName(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;

  var result = raw.trim();

  // Collapse internal whitespace
  result = result.replaceAll(RegExp(r'\s+'), ' ');

  // Case-fold (lowercase)
  result = result.toLowerCase();

  return result.isEmpty ? null : result;
}

/// Check if a name contains masking characters (§6.6).
///
/// If either side contains masking characters (*, •, xx runs),
/// the name is treated as unavailable for composite matching.
bool isNameMasked(String? name) {
  if (name == null) return true;
  return _maskChars.hasMatch(name);
}

/// Mask runs inside a digit string, e.g. `0300****567`.
final _digitMask = RegExp(r'[*•]+|[xX]{2,}');

/// Normalise a digit string (§6.7): keep `0-9` only.
///
/// Digits are shown "as is, possibly partial". When the string contains a
/// mask, only what follows the last mask is a reliable suffix of the real
/// number, so only that part is kept (`0300****567` → `567`).
/// Fewer than 4 digits means unavailable (null).
String? normaliseDigits(String? raw) {
  if (raw == null) return null;

  final visible = raw.split(_digitMask).last;
  final digitsOnly = visible.replaceAll(RegExp(r'[^0-9]'), '');
  return digitsOnly.length < 4 ? null : digitsOnly;
}
/// True when both digit strings are usable (4+ digits) and the shorter is not
/// a suffix of the longer (§6.7, §9.3 step C.7). If either side is unavailable
/// there is nothing to compare, so this is false.
bool doDigitsConflict(String? a, String? b) {
  final normA = normaliseDigits(a);
  final normB = normaliseDigits(b);
  if (normA == null || normB == null) return false;

  return normA.length <= normB.length
      ? !normB.endsWith(normA)
      : !normA.endsWith(normB);
}

/// Digits "match" unless both sides have them and they disagree (§6.7).
bool doDigitsMatch(String? a, String? b) => !doDigitsConflict(a, b);

/// Exact, case-insensitive name equality for composite matching (§6.7).
///
/// No fuzzy matching, no stripping of titles or initials. A name that is
/// missing or masked (`*`, `•`, runs of `x`) on either side is unavailable,
/// so this is false.
bool namesMatchExactly(String? a, String? b) {
  if (isNameMasked(a) || isNameMasked(b)) return false;
  final normA = normaliseName(a);
  final normB = normaliseName(b);
  return normA != null && normA == normB;
}