import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/actions/action_context.dart';
import 'package:paidcheck/actions/action_result.dart';
import 'package:paidcheck/actions/check_actions.dart';
import 'package:paidcheck/billing/plan_gate.dart';
import 'package:paidcheck/check/check_flow.dart';
import 'package:paidcheck/core/models/models.dart';

import 'check_rig.dart';

class _ThrowingUsed implements UsedReceiptRepository {
  final UsedReceiptRepository inner;
  _ThrowingUsed(this.inner);
  @override
  Future<Map<String, UsedReceipt>> all() => inner.all();
  @override
  Future<UsedReceipt?> byTid(String tid) => inner.byTid(tid);
  @override
  Future<void> add(UsedReceipt receipt) => throw StateError('disk full');
}

VerdictCode codeOf(CheckOutcome? o) => o!.check.verdict;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  test('1 · a free check is used on the server before OCR; offline or at the limit nothing is read; Check again is free; Pro does not count', () async {
    final r = await _rig();
    final names = ['Ali', 'Bilal', 'Chand', 'Danish', 'Eman'];
    CheckOutcome? first;
    for (var i = 0; i < 5; i++) {
      final o = await r.scan(r.receipt(1000 + i * 100, name: names[i]));
      first ??= o;
      expect(o!.check.counted, isTrue, reason: 'check ${i + 1} used a free check');
      expect(r.server.used, i + 1, reason: 'the server count moves before the check is stored');
    }
    expect((await r.gate.info()).freeChecksLeft, 0);
    expect(r.ocr.calls, 5);

    // Limit reached: no OCR at all, and editing an old check (a new check) is refused too.
    r.ocr.lines = r.receipt(2000, name: 'Faraz');
    final blocked = await r.flow.begin(r.image());
    expect((blocked as IntakeBlocked).reason, GateDenied.limitReached);
    expect((await r.flow.startEdit()).denied, GateDenied.limitReached);
    expect(r.ocr.calls, 5, reason: 'the gate comes before OCR');
    expect((await r.checks.summaries()).length, 5);

    // Check again is free and works at the limit.
    expect(await r.flow.recheck(first!.check.id), isNotNull);
    expect(r.server.calls, 7, reason: 'rechecking never asks the server');
    expect(r.drains, 1);

    // Offline on the free plan: nothing is read, and the person is told to connect.
    final off = await _rig();
    off.server.offline = true;
    off.ocr.lines = off.receipt(1500, name: 'Ali');
    expect((await off.flow.begin(off.image()) as IntakeBlocked).reason, GateDenied.offline);
    expect(off.ocr.calls, 0);
    expect(PlanGate.offlineMessage, 'Connect to the internet to use free checks.');

    // Pro: stored as not counted.
    final pro = await _rig(gate: FakeGate(pro: true));
    expect((await pro.scan(pro.receipt(1500, name: 'Ali')))!.check.counted, isFalse);
    await r.close();
    await off.close();
    await pro.close();
  });
  test('2 · every verdict through the real flow: fast path, review form, tracking gap', () async {
    final r = await _rig(gate: FakeGate());

    await r.pay(1500, tid: '8T4K2M9QXL');
    final v1 = await r.scan(r.receipt(1500, tid: '8T4K2M9QXL', name: 'Ayesha Khan'));
    expect(codeOf(v1), VerdictCode.verifiedMatch);
    expect(v1!.payment!.transactionId, '8T4K2M9QXL');

    await r.pay(2000, name: 'Bilal Ahmed');
    expect(codeOf(await r.scan(r.receipt(2000, name: 'Bilal Ahmed'))), VerdictCode.likelyMatch);

    await r.pay(3000, name: 'Usman Tariq', receivedAt: at(14, 29));
    await r.pay(3000, name: 'Usman Tariq', receivedAt: at(14, 32));
    final v3 = await r.scan(r.receipt(3000, name: 'Usman Tariq'));
    expect(codeOf(v3), VerdictCode.multipleCandidates);
    expect(v3!.candidates, hasLength(2));

    expect(codeOf(await r.scan(r.receipt(4000, name: 'Kamran Javed'))), VerdictCode.noPaymentFound);

    // Receipt older than setup.
    await r.settings.completeOnboarding(at(14, 0));
    final v6 = await r.scan(r.receipt(1800, name: 'Imran Ali', time: '20/10/2026 13:00'));
    expect(codeOf(v6), VerdictCode.predatesLedger);
    expect(v6!.check.verdictReason, isNull);

    // Receipt inside a period PaidCheck was not listening: also verdict 6, never verdict 7.
    await r.gaps.addClosed(at(14, 20), at(14, 35));
    final gap = await r.scan(r.receipt(5000, name: 'Sara Khan'));
    expect(codeOf(gap), VerdictCode.predatesLedger);
    expect(gap!.check.verdictReason, VerdictReason.trackingGap);

    // Amount not read, or OCR failed: the review form, and the person's fixes are marked edited.
    r.ocr.lines = ['JazzCash', 'Transaction ID: ZZZ999111'];
    final unclear = await r.flow.begin(r.image()) as IntakeRead;
    expect(unclear.reading.extraction.fastPath, isFalse);
    r.ocr.lines = null;
    final failed = await r.flow.begin(r.image()) as IntakeRead;
    expect(failed.reading.extraction.ocrFailed, isTrue);
    final fixed = await r.flow.submit(CheckInput(
      fields: const ReceiptFields(amountPaisa: 600000, payerName: 'kamran javed'),
      imageSha256: failed.reading.imageSha256,
      edited: true,
      orderNote: 'Cake',
    ));
    expect(fixed.check.fieldsEdited, isTrue);
    expect(fixed.check.orderNote, 'Cake');
    await r.close();
  });

  test('3 · actions: link, confirm, hold-dispatch, log TID, reject, unlink; used receipts block reuse', () async {
    final r = await _rig(gate: FakeGate());
    final a = r.actions;

    // Claim & Lock, then Mark Fulfilled from the claimed check.
    final p2 = await r.pay(2500, name: 'Bilal Ahmed');
    final c1 = (await r.scan(r.receipt(2500, name: 'Bilal Ahmed')))!.check;
    expect(await a.claimLock.run(c1.id), isA<ActionDone>());
    var pay = (await r.ledger.byId(p2))!;
    expect((pay.status, pay.claimedByCheckId), (PaymentStatus.claimed, c1.id));
    expect(await r.used.all(), isEmpty, reason: 'the TID is used up only on Confirm order');
    expect(await a.markFulfilled.run(c1.id), isA<ActionDone>());
    expect((await r.ledger.byId(p2))!.status, PaymentStatus.fulfilled);
    expect((await r.checks.byId(c1.id))!.status, CheckStatus.fulfilled);

    // Verified match: confirming locks the TID, so the same receipt is verdict 4 afterwards.
    await r.pay(1500, tid: '8T4K2M9QXL');
    final c2 = (await r.scan(r.receipt(1500, tid: '8T4K2M9QXL', name: 'Ayesha Khan')))!.check;
    expect(await a.markFulfilled.run(c2.id), isA<ActionDone>());
    expect((await r.used.byTid('8T4K2M9QXL'))!.source, UsedReceiptSource.fulfilled);
    final again = await r.scan(r.receipt(1500, tid: '8T4K2M9QXL', name: 'Ayesha Khan'));
    expect(codeOf(again), VerdictCode.receiptAlreadyFulfilled);
    expect(again!.check.verdictReason, VerdictReason.tidUsed);
    expect(again.originalCheck!.id, c2.id);

    // Same screenshot image again, different words: IMAGE_REUSED.
    await r.pay(1700, tid: 'IMG111222', name: 'Omar Sheikh');
    final same = r.image('same-image');
    final c3 = (await r.scan(r.receipt(1700, tid: 'IMG111222', name: 'Omar Sheikh'), bytes: same))!.check;
    await a.markFulfilled.run(c3.id);
    final reused = await r.scan(['JazzCash', 'Amount: Rs 9,999', 'From: Someone Else'], bytes: same);
    expect(reused!.check.verdictReason, VerdictReason.imageReused);

    // Large amount: link & hold, and confirming needs the owner's bank-app confirmation.
    await r.pay(6000, name: 'Hira Siddiqui');
    final c4 = (await r.scan(r.receipt(6000, name: 'Hira Siddiqui')))!.check;
    expect(c4.holdDispatch, isTrue);
    await a.claimLock.run(c4.id);
    final refused = await a.markFulfilled.run(c4.id);
    expect((refused as ActionRefused).reason, RefusalReason.needsOwnerConfirmation);
    expect((await r.checks.byId(c4.id))!.status, CheckStatus.claimed);
    expect(await a.markFulfilled.run(c4.id, ownerConfirmed: true), isA<ActionDone>());

    // Log TID (verdict 6): needs a TID; logs it as manual.
    final old = (await r.scan(r.receipt(2200, tid: 'OLD123456', name: 'Nadia Khan', time: '01/10/2026 10:00')))!.check;
    expect(old.verdict, VerdictCode.predatesLedger);
    expect(await a.logTid.run(old.id), isA<ActionDone>());
    expect((await r.used.byTid('OLD123456'))!.source, UsedReceiptSource.loggedManually);
    expect((await r.checks.byId(old.id))!.status, CheckStatus.fulfilled);
    final noTid = (await r.scan(r.receipt(2300, name: 'Fahad Ali', time: '01/10/2026 10:00')))!.check;
    expect((await a.logTid.run(noTid.id) as ActionRefused).reason, RefusalReason.noTid);

    // Reject (verdict 7), and Unlink a claimed order.
    final none = (await r.scan(r.receipt(4400, name: 'Gul Khan')))!.check;
    expect(await a.reject.run(none.id), isA<ActionDone>());
    expect((await r.checks.byId(none.id))!.status, CheckStatus.rejected);
    final p9 = await r.pay(2600, name: 'Hamza Ali');
    final c9 = (await r.scan(r.receipt(2600, name: 'Hamza Ali')))!.check;
    await a.claimLock.run(c9.id);
    expect(await a.unlink.run(c9.id), isA<ActionDone>());
    expect((await r.ledger.byId(p9))!.status, PaymentStatus.unclaimed);
    expect((await r.checks.byId(c9.id))!.status, CheckStatus.open);
    await r.close();
  });

  test('4 · an action re-runs the matcher first and aborts if things changed; a failure rolls everything back', () async {
    final r = await _rig(gate: FakeGate());
    final p = await r.pay(3500, name: 'Zara Ali');
    final x = (await r.scan(r.receipt(3500, name: 'Zara Ali')))!.check;
    final y = (await r.scan(r.receipt(3500, name: 'Zara Ali')))!.check;
    expect([x.verdict, y.verdict], [VerdictCode.likelyMatch, VerdictCode.likelyMatch]);

    expect(await r.actions.claimLock.run(y.id), isA<ActionDone>());
    final lost = await r.actions.claimLock.run(x.id);
    expect((lost as ActionAborted).verdict.code, VerdictCode.conflictAlreadyClaimed);
    expect((await r.ledger.byId(p))!.claimedByCheckId, y.id, reason: 'nothing was taken from the other order');
    expect((await r.checks.byId(x.id))!.status, CheckStatus.open);
    expect((await r.checks.byId(x.id))!.verdict, VerdictCode.conflictAlreadyClaimed, reason: 'the new verdict is stored');

    // A failure part-way through Confirm order leaves no half-finished state.
    await r.pay(1500, tid: 'ROLL12345');
    final c = (await r.scan(r.receipt(1500, tid: 'ROLL12345', name: 'Ayesha Khan')))!.check;
    final broken = CheckActions(ActionContext(
      ledger: r.ledger, checks: r.checks, used: _ThrowingUsed(r.used), conflicts: r.conflicts,
      evaluator: r.evaluator, tx: r.tx, clock: r.clock,
    ));
    await expectLater(broken.markFulfilled.run(c.id), throwsStateError);
    expect((await r.checks.byId(c.id))!.status, CheckStatus.open);
    expect((await r.ledger.all()).where((x) => x.transactionId == 'ROLL12345').single.status, PaymentStatus.unclaimed);
    await r.close();
  });

  test('5 · Check again picks up a payment that arrived later and is free; editing starts a new counted check', () async {
    final r = await _rig();
    final first = (await r.scan(r.receipt(4500, name: 'Kamran Javed')))!;
    expect(first.check.verdict, VerdictCode.noPaymentFound);
    final left = (await r.gate.info()).freeChecksLeft;
    expect(left, 4);

    await r.pay(4500, name: 'Kamran Javed');
    final second = (await r.flow.recheck(first.check.id))!;
    expect(second.check.verdict, VerdictCode.likelyMatch);
    expect(second.check.id, first.check.id);
    expect(second.payment, isNotNull);
    expect((await r.gate.info()).freeChecksLeft, left, reason: 'Check again never counts');
    expect(r.drains, 1);

    // Edit after the verdict: a NEW check (asks the server) with a parent, counted; the old one stays.
    expect((await r.flow.startEdit()).allowed, isTrue);
    final edited = (await r.flow.submit(CheckInput(
      fields: const ReceiptFields(amountPaisa: 450000, payerName: 'kamran javed'),
      imageSha256: first.check.imageSha256,
      edited: true,
      parentCheckId: first.check.id,
    )));
    expect(edited.check.id, isNot(first.check.id));
    expect((edited.check.parentCheckId, edited.check.counted, edited.check.fieldsEdited), (first.check.id, true, true));
    expect((await r.gate.info()).freeChecksLeft, left - 1);
    expect((await r.checks.byId(first.check.id))!.receiptAmountPaisa, 450000);
    await r.close();
  });

  test('6 · two orders, one payment: both frozen, and the owner resolves it three ways', () async {
    final r = await _rig(gate: FakeGate());
    Future<(CheckOutcome, CheckOutcome, int)> conflict(int amount, String name) async {
      final p = await r.pay(amount, name: name);
      final a = (await r.scan(r.receipt(amount, name: name)))!;
      await r.actions.claimLock.run(a.check.id);
      final b = (await r.scan(r.receipt(amount, name: name)))!;
      expect(b.check.verdict, VerdictCode.conflictAlreadyClaimed);
      expect(b.check.status, CheckStatus.frozen);
      expect((await r.checks.byId(a.check.id))!.status, CheckStatus.frozen);
      expect(b.otherClaimant!.id, a.check.id);
      expect((await r.conflicts.openFor(p))!.checkAId, a.check.id);
      return (a, b, p);
    }

    final (a1, b1, p1) = await conflict(2500, 'Bilal Ahmed');
    final c1 = (await r.conflicts.openFor(p1))!;
    expect(await r.actions.resolveConflict.run(c1.id, ConflictResolution.aWins), isA<ActionDone>());
    expect((await r.checks.byId(a1.check.id))!.status, CheckStatus.claimed);
    expect((await r.checks.byId(b1.check.id))!.status, CheckStatus.rejected);
    expect((await r.ledger.byId(p1))!.claimedByCheckId, a1.check.id);
    expect(await r.conflicts.openFor(p1), isNull);
    expect((await r.actions.resolveConflict.run(c1.id, ConflictResolution.bWins) as ActionRefused).reason,
        RefusalReason.notAllowed, reason: 'resolving twice is refused');

    final (a2, b2, p2) = await conflict(2600, 'Sana Malik');
    await r.actions.resolveConflict.run((await r.conflicts.openFor(p2))!.id, ConflictResolution.bWins);
    expect((await r.ledger.byId(p2))!.claimedByCheckId, b2.check.id);
    expect((await r.checks.byId(b2.check.id))!.status, CheckStatus.claimed);
    expect((await r.checks.byId(a2.check.id))!.status, CheckStatus.rejected);

    final (a3, b3, p3) = await conflict(2700, 'Imran Ali');
    await r.actions.resolveConflict.run((await r.conflicts.openFor(p3))!.id, ConflictResolution.bothRejected);
    expect((await r.ledger.byId(p3))!.status, PaymentStatus.unclaimed);
    expect([(await r.checks.byId(a3.check.id))!.status, (await r.checks.byId(b3.check.id))!.status],
        [CheckStatus.rejected, CheckStatus.rejected]);
    await r.close();
  });
}

Future<Rig> _rig({FakeGate? gate}) async {
  final r = Rig(gate: gate);
  r.clock.now = now0;
  return r;
}

/// The saved details of a check as matcher input.
class CheckEvaluatorFields {
  static ReceiptFields of(ScreenshotCheck c) => ReceiptFields(
        amountPaisa: c.receiptAmountPaisa,
        payerName: c.receiptPayerName,
      );
}
