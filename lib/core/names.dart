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

/// Normalise digits string (§6.6).
///
/// Keep 0-9 only.
String? normaliseDigits(String? raw) {
  if (raw == null) return null;

  final digitsOnly = raw.replaceAll(RegExp(r'[^0-9]'), '');

  // If fewer than 4 digits, treated as unavailable (§6.6)
  if (digitsOnly.length < 4) return null;

  return digitsOnly;
}

/// Check if two digit strings match (§6.6).
///
/// Two digit strings "match" if the shorter (min length 4) is a suffix
/// of the longer. If either has fewer than 4 digits, digits are unavailable.
bool doDigitsMatch(String? a, String? b) {
  final normA = normaliseDigits(a);
  final normB = normaliseDigits(b);

  // If either is unavailable, digits comparison is skipped (not a mismatch)
  if (normA == null || normB == null) return true;

  // The shorter must be a suffix of the longer
  if (normA.length <= normB.length) {
    return normB.endsWith(normA);
  } else {
    return normA.endsWith(normB);
  }
}

/// Check if digits are available on both sides and they DON'T match.
///
/// Used in composite matching: "if both have digits and they don't match → not a candidate" (§9.3.7).
bool doDigitsConflict(String? a, String? b) {
  final normA = normaliseDigits(a);
  final normB = normaliseDigits(b);

  // If either is unavailable, no conflict
  if (normA == null || normB == null) return false;

  // Both have digits — check if they match
  if (normA.length <= normB.length) {
    return !normB.endsWith(normA);
  } else {
    return !normA.endsWith(normB);
  }
}
