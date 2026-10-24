/// Matching engine for PaidCheck (§9).
///
/// Pure function: no DB, no clock reads, no randomness.
/// Fully unit tested against the §15.2 matrix.
///
/// Implementation deferred to M3. This file contains the signature
/// and will be fleshed out in Milestone 3.
library;

import '../core/models/models.dart';
import 'verdict.dart';

/// The core matching function (§9.2, §9.3).
///
/// Pure, deterministic function with no I/O.
/// Evaluates receipt fields against the ledger to produce a verdict.
///
/// Algorithm is documented in §9.3 and must be followed in strict order.
Verdict match({
  required ReceiptFields receipt,
  required String imageSha256,
  required List<LedgerPayment> ledger,
  required Map<String, UsedReceipt> usedReceipts,
  required List<CheckSummary> priorChecks,
  required int ledgerStartAt,
  required int now,
  required MatcherSettings settings,
}) {
  // TODO: Implement in M3. Full algorithm in §9.3.
  // For now, return NO_PAYMENT_FOUND as the most conservative default (§0.6).
  return const Verdict(state: VerdictState.noPaymentFound);
}
