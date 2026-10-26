import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/core/db/check_repository.dart';
import 'package:paidcheck/core/db/database.dart';
import 'package:paidcheck/core/db/receipt_repositories.dart';
import 'package:paidcheck/core/db/settings_repository.dart';
import 'package:paidcheck/core/models/models.dart';
import 'package:paidcheck/ledger/ledger_repository.dart';

PaymentDraft draft(String tid, {int amount = 1500, int at = 1000, String name = 'Ali'}) =>
    PaymentDraft.fromNotification(
      sourcePackage: 'com.x',
      network: 'jazzcash',
      amountRaw: '$amount',
      transactionId: tid,
      senderName: name,
      receivedAt: at,
      now: at + 1,
    )!;

ScreenshotCheck check({
  int createdAt = 5000,
  String sha = 'sha',
  VerdictCode verdict = VerdictCode.noPaymentFound,
  CheckStatus status = CheckStatus.open,
  int? parent,
  bool counted = true,
}) =>
    ScreenshotCheck(
      id: 0,
      createdAt: createdAt,
      parentCheckId: parent,
      counted: counted,
      imageSha256: sha,
      receiptNetwork: 'jazzcash',
      receiptTid: 'T1',
      receiptAmountPaisa: 150000,
      receiptPayerName: 'ali',
      receiptPayerDigits: '03001234567',
      receiptTime: 4000,
      fieldsEdited: true,
      verdict: verdict,
      verdictReason: VerdictReason.tidAmountMismatch,
      holdDispatch: true,
      candidatePaymentIds: const [3, 4],
      status: status,
      orderNote: 'cake',
      lastEvaluatedAt: createdAt,
    );

void main() {
  late PaidCheckDatabase db;
  late LedgerRepository ledger;
  late CheckRepository checks;

  setUp(() {
    db = PaidCheckDatabase.forTesting(NativeDatabase.memory());
    ledger = DriftLedgerRepository(db);
    checks = DriftCheckRepository(db);
  });
  tearDown(() => db.close());

  group('LedgerRepository', () {
    test('insertIfNew adds once per dedupe key', () async {
      expect(await ledger.insertIfNew(draft('A1')), isTrue);
      expect(await ledger.insertIfNew(draft('A1', amount: 99)), isFalse);
      expect((await ledger.all()), hasLength(1));
      expect((await ledger.all()).single.amountPaisa, 150000);
    });

    test('a real database failure is NOT swallowed (so the inbox row is never acked)', () async {
      await db.customStatement('DROP TABLE ledger_payments');
      await expectLater(ledger.insertIfNew(draft('A1')), throwsA(anything));
    });

    test('receivedSince filters and orders oldest first', () async {
      await ledger.insertIfNew(draft('A', at: 3000));
      await ledger.insertIfNew(draft('B', at: 1000));
      await ledger.insertIfNew(draft('C', at: 2000));
      final r = await ledger.receivedSince(2000);
      expect(r.map((p) => p.transactionId), ['C', 'A']);
    });

    test('watchAll is newest first and live', () async {
      await ledger.insertIfNew(draft('A', at: 1000));
      final stream = ledger.watchAll();
      final first = await stream.first;
      expect(first.single.transactionId, 'A');
      final next = stream.skip(1).first;
      await ledger.insertIfNew(draft('B', at: 2000));
      expect((await next).map((p) => p.transactionId), ['B', 'A']);
    });

    test('claim, fulfill and release move the payment through its states', () async {
      await ledger.insertIfNew(draft('A'));
      final id = (await ledger.all()).single.id;
      final checkId = await checks.insert(check());

      await ledger.claim(id, checkId);
      var p = (await ledger.byId(id))!;
      expect(p.status, PaymentStatus.claimed);
      expect(p.claimedByCheckId, checkId);

      await ledger.release(id);
      p = (await ledger.byId(id))!;
      expect(p.status, PaymentStatus.unclaimed);
      expect(p.claimedByCheckId, isNull);

      await ledger.fulfill(id, 9000);
      expect((await ledger.byId(id))!.status, PaymentStatus.fulfilled);
    });

    test('acting on a missing payment fails loudly', () async {
      await expectLater(ledger.claim(99, 1), throwsStateError);
      await expectLater(ledger.fulfill(99, 1), throwsStateError);
      await expectLater(ledger.release(99), throwsStateError);
      expect(await ledger.byId(99), isNull);
    });

    test('claiming for a check that does not exist violates the foreign key', () async {
      await ledger.insertIfNew(draft('A'));
      final id = (await ledger.all()).single.id;
      await expectLater(ledger.claim(id, 12345), throwsA(anything));
    });
  });

  group('CheckRepository', () {
    test('insert and byId round-trip every PRD §6.2 field', () async {
      final parent = await checks.insert(check(sha: 'p'));
      final id = await checks.insert(check(parent: parent));
      final c = (await checks.byId(id))!;
      expect(c.parentCheckId, parent);
      expect(c.counted, isTrue);
      expect(c.imageSha256, 'sha');
      expect(c.receiptNetwork, 'jazzcash');
      expect(c.receiptTid, 'T1');
      expect(c.receiptAmountPaisa, 150000);
      expect(c.receiptPayerName, 'ali');
      expect(c.receiptPayerDigits, '03001234567');
      expect(c.receiptTime, 4000);
      expect(c.fieldsEdited, isTrue);
      expect(c.verdict, VerdictCode.noPaymentFound);
      expect(c.verdictReason, VerdictReason.tidAmountMismatch);
      expect(c.holdDispatch, isTrue);
      expect(c.candidatePaymentIds, [3, 4]);
      expect(c.status, CheckStatus.open);
      expect(c.orderNote, 'cake');
    });

    test('updateVerdict rewrites the verdict fields and nothing else', () async {
      final id = await checks.insert(check());
      await checks.updateVerdict(
        id,
        verdict: const Verdict(code: VerdictCode.likelyMatch, matchedPaymentId: null, holdDispatch: false),
        at: 7000,
      );
      final c = (await checks.byId(id))!;
      expect(c.verdict, VerdictCode.likelyMatch);
      expect(c.verdictReason, isNull);
      expect(c.holdDispatch, isFalse);
      expect(c.candidatePaymentIds, isEmpty);
      expect(c.lastEvaluatedAt, 7000);
      expect(c.receiptTid, 'T1');
      expect(c.orderNote, 'cake');
      expect(c.status, CheckStatus.open);
    });

    test('setStatus changes status, optionally the matched payment', () async {
      await ledger.insertIfNew(draft('A'));
      final pid = (await ledger.all()).single.id;
      final id = await checks.insert(check());
      await checks.setStatus(id, CheckStatus.claimed, matchedPaymentId: pid);
      var c = (await checks.byId(id))!;
      expect(c.status, CheckStatus.claimed);
      expect(c.matchedPaymentId, pid);
      await checks.setStatus(id, CheckStatus.open, clearMatch: true);
      c = (await checks.byId(id))!;
      expect(c.matchedPaymentId, isNull);
    });

    test('summaries carry what the matcher needs', () async {
      await checks.insert(check(sha: 'x', status: CheckStatus.fulfilled, verdict: VerdictCode.verifiedMatch));
      final s = (await checks.summaries()).single;
      expect(s.imageSha256, 'x');
      expect(s.status, CheckStatus.fulfilled);
      expect(s.verdict, VerdictCode.verifiedMatch);
    });

    test('openForReevaluation: only open, only none/multiple, only recent (PRD §7.4)', () async {
      await checks.insert(check(createdAt: 9000, sha: 'ok1'));
      await checks.insert(check(createdAt: 9000, sha: 'ok2', verdict: VerdictCode.multipleCandidates));
      await checks.insert(check(createdAt: 9000, sha: 'old', verdict: VerdictCode.noPaymentFound).copyOld(100));
      await checks.insert(check(createdAt: 9000, sha: 'green', verdict: VerdictCode.verifiedMatch));
      await checks.insert(check(createdAt: 9000, sha: 'done', status: CheckStatus.rejected));
      final r = await checks.openForReevaluation(createdSince: 5000);
      expect(r.map((c) => c.imageSha256).toSet(), {'ok1', 'ok2'});
    });

    test('updating a missing check fails loudly', () async {
      await expectLater(checks.setStatus(9, CheckStatus.open), throwsStateError);
    });

    test('a candidate list that is not valid JSON reads as empty, not as a crash', () async {
      final id = await checks.insert(check());
      await (db.update(db.screenshotChecks)..where((t) => t.id.equals(id)))
          .write(const ScreenshotChecksCompanion(candidatePaymentIds: Value('not json')));
      expect((await checks.byId(id))!.candidatePaymentIds, isEmpty);
    });
  });

  group('UsedReceiptRepository', () {
    test('add keeps the original record (original order time must not move)', () async {
      final used = DriftUsedReceiptRepository(db);
      final c1 = await checks.insert(check(sha: 'a'));
      final c2 = await checks.insert(check(sha: 'b'));
      await used.add(UsedReceipt(receiptTid: 'T1', checkId: c1, source: UsedReceiptSource.fulfilled, usedAt: 100));
      await used.add(UsedReceipt(receiptTid: 'T1', checkId: c2, source: UsedReceiptSource.loggedManually, usedAt: 200));
      final r = (await used.byTid('T1'))!;
      expect(r.checkId, c1);
      expect(r.usedAt, 100);
      expect(r.source, UsedReceiptSource.fulfilled);
      expect((await used.all()).keys, ['T1']);
      expect(await used.byTid('NOPE'), isNull);
    });
  });

  group('ConflictRepository', () {
    test('create, find the open conflict, resolve it', () async {
      await ledger.insertIfNew(draft('A'));
      final pid = (await ledger.all()).single.id;
      final a = await checks.insert(check(sha: 'a'));
      final b = await checks.insert(check(sha: 'b'));
      final repo = DriftConflictRepository(db);

      final id = await repo.create(paymentId: pid, existingCheckId: a, newCheckId: b, at: 10);
      expect((await repo.openFor(pid))!.id, id);
      expect((await repo.byId(id))!.isOpen, isTrue);
      expect(await repo.watchOpen().first, hasLength(1));

      await repo.resolve(id, ConflictResolution.aWins, 20);
      final c = (await repo.byId(id))!;
      expect(c.isOpen, isFalse);
      expect(c.resolution, ConflictResolution.aWins);
      expect(c.resolvedAt, 20);
      expect(await repo.openFor(pid), isNull);
      expect(await repo.watchOpen().first, isEmpty);
      await expectLater(repo.resolve(99, ConflictResolution.bWins, 1), throwsStateError);
    });
  });

  group('SettingsRepository', () {
    test('a fresh database loads the PRD defaults', () async {
      final s = await DriftSettingsRepository(db).load();
      expect(s.ceilingPaisa, 500000);
      expect(s.matchWindowMinutes, 15);
      expect(s.lookbackDays, 7);
      expect(s.onboardingComplete, isFalse);
      expect(s.consentGivenAt, isNull);
      expect(s.enabledPackages, isEmpty);
    });

    test('values round-trip', () async {
      final r = DriftSettingsRepository(db);
      await r.setMatching(ceilingPaisa: 1200000, matchWindowMinutes: 30, lookbackDays: 14);
      await r.setShopName('  Sweet Crumbs ');
      await r.setLanguage('ur');
      await r.setEnabledPackages(['a', 'b']);
      await r.setConsentGivenAt(123);
      await r.completeOnboarding(456);
      final s = await r.load();
      expect(s.ceilingPaisa, 1200000);
      expect(s.matchWindowMinutes, 30);
      expect(s.lookbackDays, 14);
      expect(s.shopName, 'Sweet Crumbs');
      expect(s.language, 'ur');
      expect(s.enabledPackages, ['a', 'b']);
      expect(s.consentGivenAt, 123);
      expect(s.ledgerStartAt, 456);
      expect(s.onboardingComplete, isTrue);
    });

    test('corrupted rows are replaced by safe defaults', () async {
      await db.customStatement("UPDATE settings SET value = 'banana' WHERE key = 'ceiling_paisa'");
      await db.customStatement("UPDATE settings SET value = '9999' WHERE key = 'match_window_minutes'");
      await db.customStatement("INSERT INTO settings (key, value) VALUES ('enabled_packages', '{oops')");
      final s = await DriftSettingsRepository(db).load();
      expect(s.ceilingPaisa, 500000);
      expect(s.matchWindowMinutes, 15);
      expect(s.enabledPackages, isEmpty);
    });

    test('watch emits on change', () async {
      final r = DriftSettingsRepository(db);
      final stream = r.watch();
      expect((await stream.first).shopName, 'My shop');
      final next = stream.skip(1).first;
      await r.setShopName('Bake');
      expect((await next).shopName, 'Bake');
    });
  });
}

extension on ScreenshotCheck {
  /// Same check, but created at [at].
  ScreenshotCheck copyOld(int at) => ScreenshotCheck(
        id: id,
        createdAt: at,
        imageSha256: imageSha256,
        verdict: verdict,
        lastEvaluatedAt: at,
      );
}
