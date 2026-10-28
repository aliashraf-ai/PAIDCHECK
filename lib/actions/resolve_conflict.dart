/// Resolve Conflict (PRD §9.4). The caller has already asked for the Owner PIN.
library;

import '../core/models/models.dart';
import 'action_context.dart';
import 'action_result.dart';

class ResolveConflictAction {
  final ActionContext _c;

  const ResolveConflictAction(this._c);

  /// Order A is the existing claimant, B the new one. The winner keeps or
  /// gets the link and the loser is rejected; "neither" releases the payment
  /// and rejects both.
  Future<ActionResult> run(int conflictId, ConflictResolution resolution) => _c.tx.run(() async {
        final conflict = await _c.conflicts.byId(conflictId);
        if (conflict == null || !conflict.isOpen) return const ActionRefused(RefusalReason.notAllowed);

        final a = conflict.checkAId;
        final b = conflict.checkBId;
        final payment = conflict.paymentId;
        switch (resolution) {
          case ConflictResolution.aWins:
            await _c.checks.setStatus(a, CheckStatus.claimed, matchedPaymentId: payment);
            await _c.checks.setStatus(b, CheckStatus.rejected);
          case ConflictResolution.bWins:
            await _c.ledger.release(payment);
            await _c.ledger.claim(payment, b);
            await _c.checks.setStatus(b, CheckStatus.claimed, matchedPaymentId: payment);
            await _c.checks.setStatus(a, CheckStatus.rejected);
          case ConflictResolution.bothRejected:
            await _c.ledger.release(payment);
            await _c.checks.setStatus(a, CheckStatus.rejected);
            await _c.checks.setStatus(b, CheckStatus.rejected);
        }
        await _c.conflicts.resolve(conflictId, resolution, _c.clock.nowMillis());
        return _c.done(b);
      });
}
