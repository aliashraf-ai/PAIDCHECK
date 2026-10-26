import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/core/db/check_repository.dart';
import 'package:paidcheck/core/db/database.dart';
import 'package:paidcheck/core/db/lifecycle_repository.dart';
import 'package:paidcheck/core/db/receipt_repositories.dart';
import 'package:paidcheck/core/models/models.dart';
import 'package:paidcheck/core/time.dart';
import 'package:paidcheck/ledger/ledger_repository.dart';

/// Retention and delete-all (PRD §6.8).
void main() {
  const now = 1000 * Span.day;
  const old = now - 181 * Span.day; // past the 180 day limit
  const fresh = now - 10 * Span.day;

  late PaidCheckDatabase db;
  late LedgerRepository ledger;
  late CheckRepository checks;
  late UsedReceiptRepository used;
  late ConflictRepository conflicts;
  late LifecycleRepository lifecycle;

  setUp(() {
    db = PaidCheckDatabase.forTesting(NativeDatabase.memory());
    ledger = DriftLedgerRepository(db);
    checks = DriftCheckRepository(db);
    used = DriftUsedReceiptRepository(db);
    conflicts = DriftConflictRepository(db);
    lifecycle = DriftLifecycleRepository(db);
  });
  tearDown(() => db.close());

  Future<int> pay(String tid, int at) async {
    await ledger.insertIfNew(PaymentDraft.fromNotification(
      sourcePackage: 'com.x', network: 'jazzcash', amountRaw: '100',
      transactionId: tid, senderName: 'Ali', receivedAt: at, now: at,
    )!);
    return (await ledger.all()).firstWhere((p) => p.transactionId == tid).id;
  }

  Future<int> chk(String sha, int at, {String? tid, CheckStatus status = CheckStatus.open, int? matched}) =>
      checks.insert(ScreenshotCheck(
        id: 0, createdAt: at, imageSha256: sha, receiptTid: tid,
        receiptAmountPaisa: 10000, receiptPayerName: 'ali', receiptPayerDigits: '03001234567',
        verdict: VerdictCode.noPaymentFound, status: status, orderNote: 'note',
        matchedPaymentId: matched, lastEvaluatedAt: at,
      ));

  Future<void> expectConsistent() async {
    final bad = await db.customSelect('PRAGMA foreign_key_check').get();
    expect(bad, isEmpty, reason: 'purge left dangling foreign keys');
  }

  test('retention constants are the PRD values', () {
    expect(DriftLifecycleRepository.ledgerRetention, 180 * Span.day);
    expect(DriftLifecycleRepository.usedReceiptRetention, 365 * Span.day);
  });

  test('payments older than 180 days go, recent ones stay', () async {
    await pay('OLD', old);
    await pay('NEW', fresh);
    await lifecycle.purgeExpired(now: now);
    expect((await ledger.all()).map((p) => p.transactionId), ['NEW']);
  });

  test('the boundary: exactly 180 days old is kept, one millisecond older is deleted', () async {
    await pay('EDGE', now - 180 * Span.day);
    await pay('PAST', now - 180 * Span.day - 1);
    await lifecycle.purgeExpired(now: now);
    expect((await ledger.all()).map((p) => p.transactionId), ['EDGE']);
  });

  test('checks older than 180 days go, recent ones stay', () async {
    await chk('old', old);
    await chk('new', fresh);
    await lifecycle.purgeExpired(now: now);
    expect((await checks.summaries()).map((c) => c.imageSha256), ['new']);
  });

  test('a check that backs a used receipt is kept but loses its personal fields', () async {
    final id = await chk('backing', old, tid: 'T1', status: CheckStatus.fulfilled);
    await used.add(UsedReceipt(receiptTid: 'T1', checkId: id, source: UsedReceiptSource.fulfilled, usedAt: old));
    await lifecycle.purgeExpired(now: now);

    final c = (await checks.byId(id))!;
    expect(c.receiptTid, 'T1', reason: 'the TID must keep protecting against reuse');
    expect(c.imageSha256, 'backing');
    expect(c.receiptPayerName, isNull);
    expect(c.receiptPayerDigits, isNull);
    expect(c.orderNote, isNull);
    expect(await used.byTid('T1'), isNotNull);
    await expectConsistent();
  });

  test('used receipts live 365 days; then the receipt and its check both go', () async {
    final id = await chk('backing', now - 400 * Span.day, tid: 'T1', status: CheckStatus.fulfilled);
    await used.add(UsedReceipt(receiptTid: 'T1', checkId: id, source: UsedReceiptSource.fulfilled, usedAt: now - 366 * Span.day));
    final id2 = await chk('backing2', now - 300 * Span.day, tid: 'T2', status: CheckStatus.fulfilled);
    await used.add(UsedReceipt(receiptTid: 'T2', checkId: id2, source: UsedReceiptSource.fulfilled, usedAt: now - 300 * Span.day));

    await lifecycle.purgeExpired(now: now);

    expect(await used.byTid('T1'), isNull);
    expect(await checks.byId(id), isNull);
    expect(await used.byTid('T2'), isNotNull, reason: '300 days is inside 365');
    expect(await checks.byId(id2), isNotNull);
    await expectConsistent();
  });

  test('references into deleted rows are cleared and payments are released', () async {
    final oldPay = await pay('OLDPAY', old);
    final newPay = await pay('NEWPAY', fresh);
    final oldCheck = await chk('oldcheck', old);
    final newCheck = await chk('newcheck', fresh, matched: oldPay);
    await ledger.claim(newPay, oldCheck);

    await lifecycle.purgeExpired(now: now);

    final c = (await checks.byId(newCheck))!;
    expect(c.matchedPaymentId, isNull, reason: 'its payment was deleted');
    final p = (await ledger.byId(newPay))!;
    expect(p.claimedByCheckId, isNull);
    expect(p.status, PaymentStatus.unclaimed, reason: 'claimed by a deleted check must not stay claimed');
    await expectConsistent();
  });

  test('conflicts that mention deleted rows are deleted', () async {
    final pid = await pay('P', fresh);
    final a = await chk('a', old);
    final b = await chk('b', fresh);
    await conflicts.create(paymentId: pid, existingCheckId: a, newCheckId: b, at: fresh);
    await lifecycle.purgeExpired(now: now);
    expect(await conflicts.watchOpen().first, isEmpty);
    await expectConsistent();
  });

  test('a recent child of an old check keeps working (parent link cleared)', () async {
    final parent = await chk('parent', old);
    final child = await checks.insert(ScreenshotCheck(
      id: 0, createdAt: fresh, parentCheckId: parent, imageSha256: 'child',
      verdict: VerdictCode.noPaymentFound, lastEvaluatedAt: fresh,
    ));
    await lifecycle.purgeExpired(now: now);
    expect((await checks.byId(child))!.parentCheckId, isNull);
    await expectConsistent();
  });

  test('purge is idempotent and safe on an empty database', () async {
    await lifecycle.purgeExpired(now: now);
    await pay('OLD', old);
    await lifecycle.purgeExpired(now: now);
    await lifecycle.purgeExpired(now: now);
    expect(await ledger.all(), isEmpty);
  });

  test('deleteAll clears everything except the install id', () async {
    final p = await pay('A', fresh);
    final c = await chk('a', fresh);
    await ledger.claim(p, c);
    await used.add(UsedReceipt(receiptTid: 'T', checkId: c, source: UsedReceiptSource.fulfilled, usedAt: fresh));
    await db.customStatement("INSERT INTO settings (key, value) VALUES ('install_id', 'abc-123')");
    await db.customStatement("UPDATE settings SET value = 'Mine' WHERE key = 'ceiling_paisa'");

    await lifecycle.deleteAll();

    expect(await ledger.all(), isEmpty);
    expect(await checks.summaries(), isEmpty);
    expect(await used.all(), isEmpty);
    final keys = (await db.select(db.settings).get()).map((r) => r.key).toList();
    expect(keys, ['install_id'], reason: 'free-check limits are per phone and must survive a wipe');
    final fk = await db.customSelect('PRAGMA foreign_keys').getSingle();
    expect(fk.read<int>('foreign_keys'), 1, reason: 'foreign keys are switched back on');
  });
}
