import 'enums.dart';

/// Result of the matcher (§9). Immutable.
class Verdict {
  final VerdictCode code;
  final VerdictReason? reason;

  /// Payment behind verdicts 1, 2, 5 and 4 (`PAYMENT_FULFILLED`).
  final int? matchedPaymentId;

  /// Payments behind verdict 3, in ledger order.
  final List<int> candidatePaymentIds;

  /// Set on verdict 2 when the amount is above the ceiling (§9.3 step C).
  final bool holdDispatch;

  /// For `TID_USED`: when the receipt was first used.
  final int? usedAt;

  const Verdict({
    required this.code,
    this.reason,
    this.matchedPaymentId,
    this.candidatePaymentIds = const [],
    this.holdDispatch = false,
    this.usedAt,
  });

  /// Verdict number 1–7 as in the PRD table.
  int get number => code.number;

  @override
  bool operator ==(Object other) =>
      other is Verdict &&
      other.code == code &&
      other.reason == reason &&
      other.matchedPaymentId == matchedPaymentId &&
      _listEq(other.candidatePaymentIds, candidatePaymentIds) &&
      other.holdDispatch == holdDispatch &&
      other.usedAt == usedAt;

  @override
  int get hashCode => Object.hash(
        code,
        reason,
        matchedPaymentId,
        Object.hashAll(candidatePaymentIds),
        holdDispatch,
        usedAt,
      );

  @override
  String toString() => 'Verdict(${code.code}, reason: ${reason?.code}, '
      'matched: $matchedPaymentId, candidates: $candidatePaymentIds, '
      'hold: $holdDispatch)';
}

bool _listEq(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
