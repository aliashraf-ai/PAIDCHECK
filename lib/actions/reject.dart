/// Reject screenshot (PRD §9.4) and Unlink payment (order cancelled).
library;

import '../core/models/models.dart';
import 'action_context.dart';
import 'action_result.dart';

class RejectAction {
  final ActionContext _c;

  const RejectAction(this._c);

  /// From verdicts 4 and 7: check -> rejected.
  Future<ActionResult> run(int checkId) => _c.tx.run(() async {
        final check = await _c.load(checkId);
        if (check.status != CheckStatus.open) return const ActionRefused(RefusalReason.notAllowed);
        final v = await _c.rerun(check);
        if (_c.changed(check, v)) return _c.abort(check, v);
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
        await _c.checks.updateVerdict(check.id, verdict: await _c.rerun(reopened), at: _c.clock.nowMillis());
        return _c.done(check.id);
      });
}
