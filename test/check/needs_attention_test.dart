import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/actions/action_result.dart';
import 'package:paidcheck/core/models/models.dart';
import 'package:paidcheck/ui/verdict/verdict_actions.dart';
import 'package:paidcheck/ui/verdict/verdict_data_builder.dart';
import 'package:paidcheck/ui/view_models.dart';

import 'check_rig.dart';

void main() {
  test('Needs attention: reopened checks can be dismissed, a conflict is seen from both sides, and finished checks leave the list but stay in History', () async {
    final r = Rig(gate: FakeGate());
    r.clock.now = now0;
    bool needs(ScreenshotCheck c) => CheckView.fromCheck(c).needsAction;

    // Waiting check: a payment arrives, so a plain reject stops (the matcher changed), but Dismiss ends it.
    final waiting = (await r.scan(r.receipt(1800, name: 'Imran Ali')))!;
    expect(needs(waiting.check), isTrue, reason: 'open checks are on Home');
    await r.pay(1800, name: 'Imran Ali');
    expect(await r.actions.reject.run(waiting.check.id), isA<ActionAborted>());
    expect((await r.checks.byId(waiting.check.id))!.status, CheckStatus.open);
    expect(await r.actions.reject.run(waiting.check.id, dismiss: true), isA<ActionDone>());
    expect((await r.checks.byId(waiting.check.id))!.status, CheckStatus.rejected);

    // Linked check: Dismiss gives the payment back; a plain reject is still refused for it.
    final p = await r.pay(2200, name: 'Sana Malik');
    final linked = (await r.scan(r.receipt(2200, name: 'Sana Malik')))!;
    await r.actions.claimLock.run(linked.check.id);
    expect(needs((await r.checks.byId(linked.check.id))!), isTrue);
    final linkedView = buildVerdictData(
      (await r.flow.outcome(linked.check.id))!,
      AppSettings.defaults,
    );
    expect(
      linkedView.linked,
      isTrue,
      reason: 'a claimed check shows Confirm/Unlink, never "Link payment" again',
    );
    expect(
      verdictActions(linkedView, (_) {}).length,
      3,
      reason: 'Confirm order, Unlink payment, Not now',
    );
    expect(
      (await r.actions.reject.run(linked.check.id) as ActionRefused).reason,
      RefusalReason.notAllowed,
    );
    expect(await r.actions.reject.run(linked.check.id, dismiss: true), isA<ActionDone>());
    final freed = (await r.ledger.byId(p))!;
    expect((freed.status, freed.claimedByCheckId), (PaymentStatus.unclaimed, null));
    final dismissed = (await r.checks.byId(linked.check.id))!;
    expect((dismissed.status, dismissed.matchedPaymentId), (CheckStatus.rejected, null));

    // Conflict: the earlier order (A) is frozen too, and either side finds the conflict and the other order.
    await r.pay(2500, name: 'Bilal Ahmed');
    final a = (await r.scan(r.receipt(2500, name: 'Bilal Ahmed')))!;
    await r.actions.claimLock.run(a.check.id);
    final b = (await r.scan(r.receipt(2500, name: 'Bilal Ahmed')))!;
    final oa = (await r.flow.outcome(a.check.id))!;
    final ob = (await r.flow.outcome(b.check.id))!;
    expect(
      a.check.verdict,
      isNot(VerdictCode.conflictAlreadyClaimed),
      reason: 'A kept its old verdict',
    );
    expect((oa.conflict!.id, oa.otherClaimant!.id), (ob.conflict!.id, b.check.id));
    expect(ob.otherClaimant!.id, a.check.id);
    final da = buildVerdictData(oa, AppSettings.defaults);
    final db = buildVerdictData(ob, AppSettings.defaults);
    expect(
      (da.state, db.state),
      (VerdictCode.conflictAlreadyClaimed, VerdictCode.conflictAlreadyClaimed),
    );
    expect(da.orders.map((o) => o.label), ['Order A · this check', 'Order B']);
    expect(db.orders.map((o) => o.label), ['Order A', 'Order B · this check']);

    // The owner resolves it: the loser leaves Needs attention, the winner stays until it is confirmed.
    await r.actions.resolveConflict.run(ob.conflict!.id, ConflictResolution.aWins);
    final winner = (await r.checks.byId(a.check.id))!;
    final loser = (await r.checks.byId(b.check.id))!;
    expect((needs(winner), needs(loser)), (true, false));
    expect(await r.actions.markFulfilled.run(winner.id), isA<ActionDone>());
    expect(needs((await r.checks.byId(winner.id))!), isFalse);

    // Nothing was deleted: every check is still in History, and none of the finished ones need action.
    final all = await r.checks.watchAll().first;
    expect(all, hasLength(4));
    expect(all.where(needs), isEmpty);
    await r.close();
  });
}
