/// The check flow (PRD §8, §9): gate, read, match, store, count.
///
/// UI-free. The screens call [begin] for a new screenshot, [submit] with the
/// (possibly corrected) details, and [recheck] for Check again.
library;

import 'dart:typed_data';

import '../billing/plan_gate.dart';
import '../core/models/models.dart';
import '../core/time.dart';
import 'check_evaluator.dart';
import 'screenshot_reader.dart';

/// The result of [CheckFlow.begin].
sealed class Intake {
  const Intake();
}

/// The plan gate said no (free checks used up, or offline on the free plan).
/// OCR did not run.
class IntakeBlocked extends Intake {
  final GateDenied reason;
  const IntakeBlocked(this.reason);
}

class IntakeRead extends Intake {
  final ScreenshotReading reading;
  const IntakeRead(this.reading);
}

/// What the person confirmed (or the scan read on the fast path).
class CheckInput {
  final ReceiptFields fields;
  final String imageSha256;

  /// Any value was changed by the person after the scan.
  final bool edited;
  final String? orderNote;

  /// Set when this check was started by editing an earlier one (§8.4).
  final int? parentCheckId;

  const CheckInput({
    required this.fields,
    required this.imageSha256,
    this.edited = false,
    this.orderNote,
    this.parentCheckId,
  });
}

/// A stored check with the records its verdict screen needs.
class CheckOutcome {
  final ScreenshotCheck check;

  /// The payment behind verdicts 1, 2, 5, and 4 when a payment was fulfilled.
  final LedgerPayment? payment;

  /// The payments behind verdict 3.
  final List<LedgerPayment> candidates;

  /// Verdict 4: the earlier use of this receipt.
  final UsedReceipt? originalUse;
  final ScreenshotCheck? originalCheck;

  /// Verdict 5: the order that already holds the payment (order A).
  final ScreenshotCheck? otherClaimant;
  final Conflict? conflict;

  const CheckOutcome({
    required this.check,
    this.payment,
    this.candidates = const [],
    this.originalUse,
    this.originalCheck,
    this.otherClaimant,
    this.conflict,
  });
}

class CheckFlow {
  final ScreenshotReader _reader;
  final PlanGate _gate;
  final CheckEvaluator _evaluator;
  final LedgerRepository _ledger;
  final CheckRepository _checks;
  final UsedReceiptRepository _used;
  final ConflictRepository _conflicts;
  final TransactionRunner _tx;
  final Clock _clock;

  /// Pulls any waiting notifications into the ledger (Check again, §9.4).
  final Future<void> Function() _drainInbox;

  CheckFlow({
    required this._reader,
    required this._gate,
    required this._evaluator,
    required this._ledger,
    required this._checks,
    required this._used,
    required this._conflicts,
    required this._tx,
    required this._clock,
    required this._drainInbox,
  });

  /// Gate first, OCR second (PRD §8.1): a free check is used on the server
  /// before the image is read, and a blocked plan never reads it.
  Future<Intake> begin(Uint8List imageBytes) async {
    final d = await _gate.authorizeNewCheck();
    if (!d.allowed) return IntakeBlocked(d.denied!);
    return IntakeRead(await _reader.read(imageBytes));
  }

  /// Editing a verdict starts a NEW check (PRD §8.4), so it goes through the
  /// gate like a shared screenshot. Call this when the edit starts; [submit]
  /// then stores the check without asking again.
  Future<GateDecision> startEdit() => _gate.authorizeNewCheck();

  /// Runs the matcher on [input] and stores it as a new check. The gate has
  /// already been passed ([begin] or [startEdit]). A new check is stored as
  /// counted unless the person has Pro (§8.4).
  Future<CheckOutcome> submit(CheckInput input) async {
    final pro = (await _gate.info()).isPro;
    final now = _clock.nowMillis();

    final id = await _tx.run(() async {
      final verdict = await _evaluator.run(input.fields, input.imageSha256, now: now);
      final id = await _checks.insert(ScreenshotCheck(
        id: 0,
        createdAt: now,
        parentCheckId: input.parentCheckId,
        counted: !pro,
        imageSha256: input.imageSha256,
        receiptNetwork: input.fields.network?.id,
        receiptTid: input.fields.tid,
        receiptAmountPaisa: input.fields.amountPaisa,
        receiptPayerName: input.fields.payerName,
        receiptPayerDigits: input.fields.payerDigits,
        receiptTime: input.fields.receiptTime,
        fieldsEdited: input.edited,
        verdict: verdict.code,
        verdictReason: verdict.reason,
        holdDispatch: verdict.holdDispatch,
        matchedPaymentId: verdict.matchedPaymentId,
        candidatePaymentIds: verdict.candidatePaymentIds,
        orderNote: input.orderNote,
        lastEvaluatedAt: now,
      ));
      await _freezeIfConflict(id, verdict, now);
      return id;
    });
    return (await outcome(id))!;
  }

  /// Check again: drains the inbox, re-runs the matcher on the saved,
  /// unchanged details, updates the verdict. Free, never counts.
  Future<CheckOutcome?> recheck(int checkId) async {
    try {
      await _drainInbox();
    } catch (_) {
      // Native side unreachable: still re-run on what the ledger has.
    }
    final now = _clock.nowMillis();
    await _tx.run(() async {
      final check = await _checks.byId(checkId);
      if (check == null || check.status != CheckStatus.open) return;
      final verdict = await _evaluator.run(
        CheckEvaluator.fieldsOf(check),
        check.imageSha256,
        selfCheckId: checkId,
        now: now,
      );
      await _checks.updateVerdict(checkId, verdict: verdict, at: now);
      await _freezeIfConflict(checkId, verdict, now);
    });
    return outcome(checkId);
  }

  /// Verdict 5: both orders go on hold and the owner decides (PRD §9.4 Freeze).
  Future<void> _freezeIfConflict(int checkId, Verdict v, int now) async {
    final paymentId = v.matchedPaymentId;
    if (v.code != VerdictCode.conflictAlreadyClaimed || paymentId == null) return;
    final payment = await _ledger.byId(paymentId);
    final holder = payment?.claimedByCheckId;
    if (payment == null || holder == null || holder == checkId) return;

    if (await _conflicts.openFor(paymentId) == null) {
      await _conflicts.create(paymentId: paymentId, existingCheckId: holder, newCheckId: checkId, at: now);
      await _checks.setStatus(holder, CheckStatus.frozen);
    }
    await _checks.setStatus(checkId, CheckStatus.frozen);
  }

  /// Loads a check with everything its verdict screen shows.
  Future<CheckOutcome?> outcome(int checkId) async {
    final check = await _checks.byId(checkId);
    if (check == null) return null;

    final payment = check.matchedPaymentId == null ? null : await _ledger.byId(check.matchedPaymentId!);
    final candidates = <LedgerPayment>[];
    for (final id in check.candidatePaymentIds) {
      final p = await _ledger.byId(id);
      if (p != null) candidates.add(p);
    }

    UsedReceipt? use;
    ScreenshotCheck? original;
    if (check.verdict == VerdictCode.receiptAlreadyFulfilled && check.receiptTid != null) {
      use = await _used.byTid(check.receiptTid!);
      if (use != null) original = await _checks.byId(use.checkId);
    }

    ScreenshotCheck? other;
    Conflict? conflict;
    // A frozen check is on one side of a conflict (the earlier order or the new
    // one); `other` is whichever order is on the opposite side.
    final inConflict = check.verdict == VerdictCode.conflictAlreadyClaimed || check.status == CheckStatus.frozen;
    if (inConflict && payment != null) {
      conflict = await _conflicts.openFor(payment.id);
      final otherId = conflict == null
          ? payment.claimedByCheckId
          : (conflict.checkAId == checkId ? conflict.checkBId : conflict.checkAId);
      if (otherId != null && otherId != checkId) other = await _checks.byId(otherId);
    }
    return CheckOutcome(
      check: check,
      payment: payment,
      candidates: candidates,
      originalUse: use,
      originalCheck: original,
      otherClaimant: other,
      conflict: conflict,
    );
  }
}
