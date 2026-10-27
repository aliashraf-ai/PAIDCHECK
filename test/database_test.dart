import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/core/db/database.dart';
import 'package:paidcheck/core/db/receipt_repositories.dart';
import 'package:paidcheck/core/db/settings_repository.dart';
import 'package:paidcheck/ledger/ledger_repository.dart';
import 'package:paidcheck/core/models/models.dart';

void main() {
  late PaidCheckDatabase db;
  late LedgerRepository ledger;
  late SettingsRepository settingsRepo;
  late UsedReceiptRepository used;

  setUp(() {
    db = PaidCheckDatabase.forTesting(NativeDatabase.memory());
    ledger = DriftLedgerRepository(db);
    settingsRepo = DriftSettingsRepository(db);
    used = DriftUsedReceiptRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('Drift Schema & Migrations (§6, §16 M1)', () {
    test('schema version is 2 (v2 adds parent_check_id, counted, hold_dispatch)', () {
      expect(db.schemaVersion, 3);
    });

    test('default settings are seeded on create (§11)', () async {
      final ceiling = await settingsRepo.getRaw('ceiling_paisa');
      final window = await settingsRepo.getRaw('match_window_minutes');
      final lookback = await settingsRepo.getRaw('lookback_days');
      final onboarding = await settingsRepo.getRaw('onboarding_complete');

      expect(ceiling, '500000'); // Rs 5,000 in paisa
      expect(window, '15'); // 15 minutes
      expect(lookback, '7'); // 7 days
      expect(onboarding, 'false');
    });

    test('ledger_payments table insertion and dedupe_key UNIQUE constraint (§6.1)', () async {
      const dedupeKey = 'com.techlogix.mobilinkcustomer|ABC12345';

      final payment1 = PaymentDraft.fromNotification(
        sourcePackage: 'com.techlogix.mobilinkcustomer',
        network: 'jazzcash',
        amountRaw: '1,500',
        transactionId: 'ABC12345',
        receivedAt: 1700000000000,
        now: 1700000001000,
      )!;
      expect(payment1.dedupeKey, dedupeKey);

      final inserted1 = await ledger.insertIfNew(payment1);
      expect(inserted1, true);

      final allPayments = await ledger.all();
      expect(allPayments.length, 1);
      expect(allPayments.first.transactionId, 'ABC12345');
      expect(allPayments.first.network, PaymentNetwork.jazzcash);
      expect(allPayments.first.status, PaymentStatus.unclaimed);

      // Duplicate dedupe_key should be ignored (§7.4)
      final payment2 = PaymentDraft.fromNotification(
        sourcePackage: 'com.techlogix.mobilinkcustomer',
        network: 'jazzcash',
        amountRaw: '1,500',
        transactionId: 'ABC12345',
        receivedAt: 1700000000000,
        now: 1700000002000,
      )!;

      final inserted2 = await ledger.insertIfNew(payment2);
      expect(inserted2, false);

      final paymentsAfterDup = await ledger.all();
      expect(paymentsAfterDup.length, 1);
    });
    test('screenshot_checks and foreign keys work (§6.2, §6.3)', () async {
      // Insert payment first
      final paymentId = await db.into(db.ledgerPayments).insert(
        LedgerPaymentsCompanion.insert(
          sourcePackage: 'com.easypaisa.easypaisa',
          network: PaymentNetwork.easypaisa,
          amountPaisa: 250000,
          receivedAt: 1700000000000,
          ingestedAt: 1700000001000,
          dedupeKey: 'ep|test|1',
        ),
      );

      // Insert check referencing payment
      final checkId = await db.into(db.screenshotChecks).insert(
        ScreenshotChecksCompanion.insert(
          createdAt: 1700000002000,
          imageSha256: 'sha256_mock_hash_for_test',
          verdict: VerdictCode.verifiedMatch,
          lastEvaluatedAt: 1700000002000,
          matchedPaymentId: Value(paymentId),
        ),
      );

      expect(checkId, greaterThan(0));

      // Insert used_receipt referencing check (§6.3)
      await db.into(db.usedReceipts).insert(
        UsedReceiptsCompanion.insert(
          receiptTid: 'ABC12345',
          checkId: checkId,
          source: UsedReceiptSource.fulfilled,
          usedAt: 1700000003000,
        ),
      );

      final usedMap = await used.all();
      expect(usedMap.containsKey('ABC12345'), true);
      expect(usedMap['ABC12345']?.checkId, checkId);
      expect(usedMap['ABC12345']?.source, UsedReceiptSource.fulfilled);
    });

    test('conflicts table tracks conflicting checks (§6.4)', () async {
      final pId = await db.into(db.ledgerPayments).insert(
        LedgerPaymentsCompanion.insert(
          sourcePackage: 'com.sadapay.app',
          network: PaymentNetwork.sadapay,
          amountPaisa: 50000,
          receivedAt: 1700000000000,
          ingestedAt: 1700000001000,
          dedupeKey: 'sp|test|1',
        ),
      );

      final c1 = await db.into(db.screenshotChecks).insert(
        ScreenshotChecksCompanion.insert(
          createdAt: 1700000000000,
          imageSha256: 'sha_a',
          verdict: VerdictCode.likelyMatch,
          lastEvaluatedAt: 1700000000000,
        ),
      );

      final c2 = await db.into(db.screenshotChecks).insert(
        ScreenshotChecksCompanion.insert(
          createdAt: 1700000001000,
          imageSha256: 'sha_b',
          verdict: VerdictCode.likelyMatch,
          lastEvaluatedAt: 1700000001000,
        ),
      );

      final conflictId = await db.into(db.conflicts).insert(
        ConflictsCompanion.insert(
          paymentId: pId,
          checkAId: c1,
          checkBId: c2,
          createdAt: 1700000002000,
        ),
      );

      expect(conflictId, greaterThan(0));

      final allConflicts = await db.select(db.conflicts).get();
      expect(allConflicts.length, 1);
      expect(allConflicts.first.paymentId, pId);
      expect(allConflicts.first.checkAId, c1);
      expect(allConflicts.first.checkBId, c2);
    });
  });
}
