/// The matching engine (PRD §9): one pure function from a parsed receipt and
/// the stored facts to one of seven verdicts.
///
/// No I/O, no clock reads, no randomness: the same inputs always give the
/// same verdict. Imports only domain models.
library;

import '../core/models/models.dart';
import '../core/names.dart';

/// Decides the verdict for [receipt] (PRD §9.2, §9.3). Rules fire in strict
/// order; the first that applies wins.
///
/// [now] is trusted "now" in UTC epoch ms, passed in (never read here).
///
/// [selfCheckId] is the id of the check being (re-)evaluated, if it already
/// exists. It lets a re-run recognise "claimed by this very check" and not
/// count the check's own image hash or used receipt against itself. It is
/// what makes "claimed by a *different* check" (§9.3 step B.4) decidable.
///
/// [gaps] are periods when notification tracking was down. A receipt with a
/// known time that (± the match window) touches one cannot be "No payment
/// found": the payment may have been missed, so it becomes Predates Ledger,
/// verify manually (only after steps A to C found nothing). A receipt with no
/// time is never judged against gaps.
Verdict match({
  required ReceiptFields receipt,
  required String imageSha256,
  required List<LedgerPayment> ledger,
  required Map<String, UsedReceipt> usedReceipts,
  required List<CheckSummary> priorChecks,
  required int ledgerStartAt,
  required int now,
  required MatcherSettings settings,
  List<TrackingGap> gaps = const [],
  int? selfCheckId,
}) {
  // Deterministic order whatever order the caller passed.
  final payments = [...ledger]..sort((a, b) => a.id.compareTo(b.id));

  return _reuse(receipt, imageSha256, usedReceipts, priorChecks, selfCheckId) ??
      _byTransactionId(receipt, payments, selfCheckId) ??
      _composite(receipt, payments, now, settings, selfCheckId) ??
      _senderNotShown(receipt, payments, selfCheckId) ??
      _noMatch(receipt, ledgerStartAt, now, settings, gaps);
}

// ───────── Step A: reuse ─────────

Verdict? _reuse(
  ReceiptFields receipt,
  String imageSha256,
  Map<String, UsedReceipt> usedReceipts,
  List<CheckSummary> priorChecks,
  int? selfCheckId,
) {
  final tid = receipt.tid;
  final used = tid == null ? null : usedReceipts[tid];
  if (used != null && used.checkId != selfCheckId) {
    return Verdict(
      code: VerdictCode.receiptAlreadyFulfilled,
      reason: VerdictReason.tidUsed,
      usedAt: used.usedAt,
    );
  }

  final reusedImage = priorChecks.any((c) =>
      c.id != selfCheckId &&
      c.imageSha256 == imageSha256 &&
      c.status == CheckStatus.fulfilled);
  if (reusedImage) {
    return const Verdict(
      code: VerdictCode.receiptAlreadyFulfilled,
      reason: VerdictReason.imageReused,
    );
  }
  return null;
}

// ───────── Step B: same-network TID ─────────

Verdict? _byTransactionId(
  ReceiptFields receipt,
  List<LedgerPayment> payments,
  int? selfCheckId,
) {
  final tid = receipt.tid;
  if (tid == null) return null;

  final found = payments.where((p) => p.transactionId == tid && _sameNetwork(receipt, p));
  if (found.isEmpty) return null;
  final p = found.first;

  if (p.status == PaymentStatus.fulfilled) {
    return Verdict(
      code: VerdictCode.receiptAlreadyFulfilled,
      reason: VerdictReason.paymentFulfilled,
      matchedPaymentId: p.id,
    );
  }
  if (_claimedByOther(p, selfCheckId)) {
    return Verdict(code: VerdictCode.conflictAlreadyClaimed, matchedPaymentId: p.id);
  }
  // A real payment with this TID exists, but not for this amount (or the
  // amount could not be read): never green.
  if (receipt.amountPaisa == null || receipt.amountPaisa != p.amountPaisa) {
    return Verdict(
      code: VerdictCode.noPaymentFound,
      reason: VerdictReason.tidAmountMismatch,
      matchedPaymentId: p.id,
    );
  }
  return Verdict(code: VerdictCode.verifiedMatch, matchedPaymentId: p.id);
}

/// "Same network when both are known" (§9.3 step B.3).
bool _sameNetwork(ReceiptFields receipt, LedgerPayment p) {
  final r = receipt.network;
  if (r == null || !r.isKnown || !p.network.isKnown) return true;
  return r == p.network;
}

bool _claimedByOther(LedgerPayment p, int? selfCheckId) =>
    p.status == PaymentStatus.claimed && p.claimedByCheckId != selfCheckId;

// ───────── Step C: composite (amount + exact name + time) ─────────

Verdict? _composite(
  ReceiptFields receipt,
  List<LedgerPayment> payments,
  int now,
  MatcherSettings settings,
  int? selfCheckId,
) {
  final amount = receipt.amountPaisa;
  final name = receipt.payerName;
  if (amount == null || isNameMasked(name)) return null;

  // Window (§9.3 C.6): around the receipt time if there is one, otherwise
  // the last `window` up to now. Both ends inclusive.
  final t = receipt.receiptTime;
  final from = (t ?? now) - settings.windowMs;
  final to = t == null ? now : t + settings.windowMs;

  final candidates = payments.where((p) =>
      p.amountPaisa == amount &&
      namesMatchExactly(p.senderName, name) &&
      p.receivedAt >= from &&
      p.receivedAt <= to &&
      !doDigitsConflict(p.senderDigits, receipt.payerDigits));

  // A payment this check already holds counts as available to it.
  final open = candidates
      .where((p) =>
          p.status == PaymentStatus.unclaimed ||
          (p.status == PaymentStatus.claimed && p.claimedByCheckId == selfCheckId))
      .toList();
  final claimed = candidates.where((p) => _claimedByOther(p, selfCheckId));
  final fulfilled = candidates.where((p) => p.status == PaymentStatus.fulfilled);

  if (open.length == 1) {
    return Verdict(
      code: VerdictCode.likelyMatch,
      matchedPaymentId: open.single.id,
      holdDispatch: amount > settings.ceilingPaisa,
    );
  }
  if (open.length > 1) {
    return Verdict(
      code: VerdictCode.multipleCandidates,
      candidatePaymentIds: open.map((p) => p.id).toList(),
    );
  }
  if (claimed.isNotEmpty) {
    return Verdict(
      code: VerdictCode.conflictAlreadyClaimed,
      matchedPaymentId: claimed.first.id,
    );
  }
  if (fulfilled.isNotEmpty) {
    return Verdict(
      code: VerdictCode.receiptAlreadyFulfilled,
      reason: VerdictReason.paymentFulfilled,
      matchedPaymentId: fulfilled.first.id,
    );
  }
  return null;
}

// ───────── Step C2: the receipt does not show the sender ─────────

/// How close a payment's arrival must be to the time printed on a receipt that shows no sender name.
const senderNotShownWindowMs = 10 * 60 * 1000;

/// A receipt with an amount and a time but no (readable) sender name cannot meet the exact-name rule.
/// If exactly one unclaimed payment has that exact amount within 10 minutes of the printed time, the
/// owner is shown it to verify by hand: still "no payment found" (never green or blue), with the reason
/// and the payment attached. Zero or several fits leave the plain verdict.
Verdict? _senderNotShown(ReceiptFields receipt, List<LedgerPayment> payments, int? selfCheckId) {
  final amount = receipt.amountPaisa;
  final t = receipt.receiptTime;
  if (amount == null || t == null || !isNameMasked(receipt.payerName)) return null;

  final fits = payments
      .where((p) =>
          p.amountPaisa == amount &&
          (p.receivedAt - t).abs() <= senderNotShownWindowMs &&
          !doDigitsConflict(p.senderDigits, receipt.payerDigits) &&
          (p.status == PaymentStatus.unclaimed ||
              (p.status == PaymentStatus.claimed && p.claimedByCheckId == selfCheckId)))
      .toList();
  if (fits.length != 1) return null;
  return Verdict(
    code: VerdictCode.noPaymentFound,
    reason: VerdictReason.senderNameMissing,
    matchedPaymentId: fits.single.id,
  );
}
// ───────── Step D: nothing matched ─────────

Verdict _noMatch(
  ReceiptFields receipt,
  int ledgerStartAt,
  int now,
  MatcherSettings settings,
  List<TrackingGap> gaps,
) {
  final t = receipt.receiptTime;
  if (t != null && (t < ledgerStartAt || t < now - settings.lookbackMs)) {
    return const Verdict(code: VerdictCode.predatesLedger);
  }
  // Only a known receipt time can fall in a gap; without one there is nothing
  // to say the payment was missed, so it is plainly "No payment found".
  if (t != null) {
    final from = t - settings.windowMs;
    final to = t + settings.windowMs;
    if (gaps.any((g) => g.overlaps(from, to))) {
      return const Verdict(code: VerdictCode.predatesLedger, reason: VerdictReason.trackingGap);
    }
  }
  return const Verdict(code: VerdictCode.noPaymentFound);
}
