/// Reject screenshot (PRD §9.4) and Unlink payment (order cancelled).
library;

import '../core/models/models.dart';
import 'action_context.dart';
import 'action_result.dart';

class RejectAction {
  final ActionContext _c;

  const RejectAction(this._c);

  /// From verdicts 4 and 7: check -> rejected.
  ///
  /// [dismiss] is the owner's "get this out of Needs attention" from the
  /// check's own screen. It ends the check even if the matcher would now say
  /// something else, and also works on a claimed check (the Owner PIN has been
  /// asked): the linked payment goes back to unclaimed. The check stays in
  /// History as rejected.
  Future<ActionResult> run(int checkId, {bool dismiss = false}) => _c.tx.run(() async {
    final check = await _c.load(checkId);
    final claimedPayment = check.matchedPaymentId;
    if (dismiss && check.status == CheckStatus.claimed && claimedPayment != null) {
      await _c.ledger.release(claimedPayment);
      await _c.checks.setStatus(check.id, CheckStatus.rejected, clearMatch: true);
      return _c.done(check.id);
    }
    if (check.status != CheckStatus.open) return const ActionRefused(RefusalReason.notAllowed);
    if (!dismiss) {
      final v = await _c.rerun(check);
      if (_c.changed(check, v)) return _c.abort(check, v);
    }
    await _c.checks.setStatus(check.id, CheckStatus.rejected);
    return _c.done(check.id);
  });
}

class UnlinkAction {
  final ActionContext _c;

  const UnlinkAction(this._c);

  /// Owner PIN already asked. Payment -> unclaimed, check -> open again.
  Future<ActionResult> run(int checkId) => _c.tx.run(() async {
    final check = await _c.load(checkId);
    final payment = check.matchedPaymentId;
    if (check.status != CheckStatus.claimed || payment == null) {
      return const ActionRefused(RefusalReason.notAllowed);
    }
    await _c.ledger.release(payment);
    await _c.checks.setStatus(check.id, CheckStatus.open, clearMatch: true);
    final reopened = await _c.load(check.id);
    await _c.checks.updateVerdict(
      check.id,
      verdict: await _c.rerun(reopened),
      at: _c.clock.nowMillis(),
    );
    return _c.done(check.id);
  });
}
