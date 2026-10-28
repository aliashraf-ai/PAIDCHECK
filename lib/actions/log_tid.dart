/// Log TID / "I checked - mark as used" (PRD §9.4). The caller has already
/// asked for the Owner PIN.
library;

import '../core/models/models.dart';
import 'action_context.dart';
import 'action_result.dart';

class LogTidAction {
  final ActionContext _c;

  const LogTidAction(this._c);

  /// From verdict 6. TID -> `used_receipts(logged_manually)`, check ->
  /// fulfilled. Refused when the receipt has no TID.
  Future<ActionResult> run(int checkId) => _c.tx.run(() async {
        final check = await _c.load(checkId);
        final tid = check.receiptTid;
        if (tid == null) return const ActionRefused(RefusalReason.noTid);
        if (check.status != CheckStatus.open || check.verdict != VerdictCode.predatesLedger) {
          return const ActionRefused(RefusalReason.notAllowed);
        }

        final v = await _c.rerun(check);
        if (v.code != VerdictCode.predatesLedger) return _c.abort(check, v);

        await _c.used.add(UsedReceipt(
          receiptTid: tid,
          checkId: check.id,
          source: UsedReceiptSource.loggedManually,
          usedAt: _c.clock.nowMillis(),
        ));
        await _c.checks.setStatus(check.id, CheckStatus.fulfilled);
        return _c.done(check.id);
      });
}
