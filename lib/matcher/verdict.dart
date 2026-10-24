/// Verdict types for the matching engine (§9.1).
///
/// The matcher returns a Verdict with one of 7 states.
library;

/// The 7 verdict states (§9.1).
enum VerdictState {
  /// 🟢 Same-network TID + amount found, unclaimed.
  verifiedMatch,

  /// 🔵 Exactly one unclaimed payment matches composite rule.
  likelyMatch,

  /// 🟠 2+ unclaimed payments fit.
  multipleCandidates,

  /// ⚠️ Receipt TID already consumed (recycled screenshot).
  receiptAlreadyFulfilled,

  /// 🚨 Payment is locked by another open order.
  conflictAlreadyClaimed,

  /// ⚪ Receipt older than install / outside lookback. Neutral, never accusatory.
  predatesLedger,

  /// ❌ No matching notification. Says "not found yet", never "fake".
  noPaymentFound,
}

/// Maps verdict state to its code string for DB storage.
String verdictStateToCode(VerdictState state) {
  return switch (state) {
    VerdictState.verifiedMatch => 'VERIFIED_MATCH',
    VerdictState.likelyMatch => 'LIKELY_MATCH',
    VerdictState.multipleCandidates => 'MULTIPLE_CANDIDATES',
    VerdictState.receiptAlreadyFulfilled => 'RECEIPT_ALREADY_FULFILLED',
    VerdictState.conflictAlreadyClaimed => 'CONFLICT_ALREADY_CLAIMED',
    VerdictState.predatesLedger => 'PREDATES_LEDGER',
    VerdictState.noPaymentFound => 'NO_PAYMENT_FOUND',
  };
}

/// Parse a verdict code string back to VerdictState.
VerdictState verdictCodeToState(String code) {
  return switch (code) {
    'VERIFIED_MATCH' => VerdictState.verifiedMatch,
    'LIKELY_MATCH' => VerdictState.likelyMatch,
    'MULTIPLE_CANDIDATES' => VerdictState.multipleCandidates,
    'RECEIPT_ALREADY_FULFILLED' => VerdictState.receiptAlreadyFulfilled,
    'CONFLICT_ALREADY_CLAIMED' => VerdictState.conflictAlreadyClaimed,
    'PREDATES_LEDGER' => VerdictState.predatesLedger,
    'NO_PAYMENT_FOUND' => VerdictState.noPaymentFound,
    _ => VerdictState.noPaymentFound,
  };
}

/// Result of the matching engine (§9).
class Verdict {
  /// The verdict state (one of 7).
  final VerdictState state;

  /// Machine-readable reason code (e.g. TID_USED, IMAGE_REUSED, TID_AMOUNT_MISMATCH).
  final String? reason;

  /// ID of the matched payment (for states 1, 2, 4:PAYMENT_FULFILLED, 5).
  final int? matchedPaymentId;

  /// IDs of candidate payments (for state 3).
  final List<int>? candidatePaymentIds;

  /// Whether dispatch should be held pending owner confirmation (§9.3.8).
  /// Set when amount > ceiling for LIKELY_MATCH.
  final bool holdDispatch;

  /// For RECEIPT_ALREADY_FULFILLED: when the receipt was originally used.
  final int? usedAt;

  const Verdict({
    required this.state,
    this.reason,
    this.matchedPaymentId,
    this.candidatePaymentIds,
    this.holdDispatch = false,
    this.usedAt,
  });

  /// Convenience: verdict number (1-7).
  int get number => state.index + 1;

  /// Convenience: verdict code string.
  String get code => verdictStateToCode(state);

  @override
  String toString() =>
      'Verdict($code, reason: $reason, matched: $matchedPaymentId, '
      'candidates: $candidatePaymentIds, hold: $holdDispatch)';
}
