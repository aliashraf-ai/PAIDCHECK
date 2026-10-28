/// Claim & Lock / Link payment to this order (PRD §9.4), and Owner: pick the
/// payment when [paymentId] is given.
library;

import '../core/models/models.dart';
import 'action_context.dart';
import 'action_result.dart';

class ClaimLockAction {
  final ActionContext _c;

  const ClaimLockAction(this._c);

  /// From verdict 2 (no [paymentId]) or verdict 3 (owner picked [paymentId]).
  /// Payment -> claimed, check -> claimed. The TID goes to `used_receipts`
  /// only on Confirm order.
  Future<ActionResult> run(int checkId, {int? paymentId}) => _c.tx.run(() async {
        final check = await _c.load(checkId);
        if (check.status != CheckStatus.open) return const ActionRefused(RefusalReason.notAllowed);

        final v = await _c.rerun(check);
        if (_c.changed(check, v)) return _c.abort(check, v);

        final picked = paymentId != null;
        final ok = picked
            ? v.code == VerdictCode.multipleCandidates && v.candidatePaymentIds.contains(paymentId)
            : v.code == VerdictCode.likelyMatch && v.matchedPaymentId != null;
        if (!ok) return const ActionRefused(RefusalReason.notAllowed);

        final id = picked ? paymentId : v.matchedPaymentId!;
        await _c.ledger.claim(id, check.id);
        if (picked) {
          await _c.checks.updateVerdict(
            check.id,
            verdict: Verdict(code: VerdictCode.likelyMatch, matchedPaymentId: id),
            at: _c.clock.nowMillis(),
          );
        }
        await _c.checks.setStatus(check.id, CheckStatus.claimed, matchedPaymentId: id);
        return _c.done(check.id);
      });
}
