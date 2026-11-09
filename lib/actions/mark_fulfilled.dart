/// Mark Fulfilled / Confirm order (PRD §9.4).
library;

import '../core/models/models.dart';
import 'action_context.dart';
import 'action_result.dart';

class MarkFulfilledAction {
  final ActionContext _c;

  const MarkFulfilledAction(this._c);

  /// From verdict 1, or from a claimed check. Payment -> fulfilled, check ->
  /// fulfilled, TID -> `used_receipts`. A hold-dispatch order also needs
  /// [ownerConfirmed] (the owner saw it in the bank app and entered the PIN).
  Future<ActionResult> run(int checkId, {bool ownerConfirmed = false}) => _c.tx.run(() async {
        final check = await _c.load(checkId);
        final claimed = check.status == CheckStatus.claimed;
        final fresh = check.status == CheckStatus.open && check.verdict == VerdictCode.verifiedMatch;
        if (!claimed && !fresh) return const ActionRefused(RefusalReason.notAllowed);
        if (check.holdDispatch && !ownerConfirmed) {
          return const ActionRefused(RefusalReason.needsOwnerConfirmation);
        }

        final v = await _c.rerun(check);
        final still = v.matchedPaymentId != null &&
            v.matchedPaymentId == check.matchedPaymentId &&
            (v.code == VerdictCode.verifiedMatch ||
                (claimed &&
                    (v.code == VerdictCode.likelyMatch ||
                        v.reason == VerdictReason.senderNameMissing)));
        if (!still) return _c.abort(check, v);

        final now = _c.clock.nowMillis();
        await _c.ledger.fulfill(v.matchedPaymentId!, now);
        await _c.checks.setStatus(check.id, CheckStatus.fulfilled, matchedPaymentId: v.matchedPaymentId);
        final tid = check.receiptTid;
        if (tid != null) {
          await _c.used.add(UsedReceipt(
            receiptTid: tid,
            checkId: check.id,
            source: UsedReceiptSource.fulfilled,
            usedAt: now,
          ));
        }
        return _c.done(check.id);
      });
}
