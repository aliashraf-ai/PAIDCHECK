/// Retention and "Delete all PaidCheck data" (PRD §6.8).
library;

import 'package:drift/drift.dart';

import '../models/enums.dart';
import '../models/repositories.dart';
import '../time.dart';
import 'database.dart';

/// drift implementation of [LifecycleRepository].
class DriftLifecycleRepository implements LifecycleRepository {
  /// Payments and checks older than this are deleted on app start.
  static const ledgerRetention = 180 * Span.day;

  /// Used receipts outlive the ledger: reuse protection (PRD §6.8).
  static const usedReceiptRetention = 365 * Span.day;

  final PaidCheckDatabase _db;

  DriftLifecycleRepository(this._db);

  /// Applies the retention rules as of [now]. Safe to run on every start.
  ///
  /// - Payments received, and checks created, more than 180 days ago are
  ///   deleted.
  /// - Used receipts older than 365 days are deleted.
  /// - A check that still backs a retained used receipt cannot be deleted
  ///   (foreign key, and the receipt must keep protecting against reuse), so
  ///   it is kept but its personal fields (payer name, digits, order note)
  ///   are cleared. Its TID, amount and image hash stay: the matcher needs
  ///   them, and they are not personal.
  @override
  Future<void> purgeExpired({required int now}) => _db.transaction(() async {
        final ledgerCutoff = now - ledgerRetention;
        final receiptCutoff = now - usedReceiptRetention;

        await (_db.delete(_db.usedReceipts)
              ..where((t) => t.usedAt.isSmallerThanValue(receiptCutoff)))
            .go();
        // A gap that ended before the oldest kept check can no longer matter.
        await (_db.delete(_db.trackingGaps)
              ..where((t) => t.endAt.isSmallerThanValue(ledgerCutoff)))
            .go();

        final oldChecks = _db.selectOnly(_db.screenshotChecks)
          ..addColumns([_db.screenshotChecks.id])
          ..where(_db.screenshotChecks.createdAt.isSmallerThanValue(ledgerCutoff));
        final oldPayments = _db.selectOnly(_db.ledgerPayments)
          ..addColumns([_db.ledgerPayments.id])
          ..where(_db.ledgerPayments.receivedAt.isSmallerThanValue(ledgerCutoff));
        final backingChecks = _db.selectOnly(_db.usedReceipts)
          ..addColumns([_db.usedReceipts.checkId]);

        // Conflicts that mention anything being deleted go first.
        await (_db.delete(_db.conflicts)
              ..where((c) =>
                  c.paymentId.isInQuery(oldPayments) |
                  c.checkAId.isInQuery(oldChecks) |
                  c.checkBId.isInQuery(oldChecks)))
            .go();

        // Scrub retained checks that still back a used receipt.
        await (_db.update(_db.screenshotChecks)
              ..where((c) =>
                  c.createdAt.isSmallerThanValue(ledgerCutoff) &
                  c.id.isInQuery(backingChecks)))
            .write(const ScreenshotChecksCompanion(
          receiptPayerName: Value(null),
          receiptPayerDigits: Value(null),
          orderNote: Value(null),
        ));

        // Break references into rows that are about to disappear.
        await (_db.update(_db.ledgerPayments)
              ..where((p) =>
                  p.claimedByCheckId.isInQuery(oldChecks) &
                  p.claimedByCheckId.isNotInQuery(backingChecks)))
            .write(const LedgerPaymentsCompanion(
          status: Value(PaymentStatus.unclaimed),
          claimedByCheckId: Value(null),
        ));
        await (_db.update(_db.screenshotChecks)
              ..where((c) => c.matchedPaymentId.isInQuery(oldPayments)))
            .write(const ScreenshotChecksCompanion(matchedPaymentId: Value(null)));
        await (_db.update(_db.screenshotChecks)
              ..where((c) =>
                  c.parentCheckId.isInQuery(oldChecks) &
                  c.parentCheckId.isNotInQuery(backingChecks)))
            .write(const ScreenshotChecksCompanion(parentCheckId: Value(null)));

        await (_db.delete(_db.screenshotChecks)
              ..where((c) =>
                  c.createdAt.isSmallerThanValue(ledgerCutoff) &
                  c.id.isNotInQuery(backingChecks)))
            .go();
        await (_db.delete(_db.ledgerPayments)
              ..where((p) => p.receivedAt.isSmallerThanValue(ledgerCutoff)))
            .go();
      });

  /// Delete all PaidCheck data (Settings -> Privacy & data). Keeps only the
  /// install ID, so free-check limits still apply (PRD §6.8). Foreign keys
  /// are switched off for the wipe because payments and checks reference
  /// each other.
  @override
  Future<void> deleteAll() async {
    await _db.customStatement('PRAGMA foreign_keys = OFF;');
    try {
      await _db.transaction(() async {
        await _db.delete(_db.conflicts).go();
        await _db.delete(_db.usedReceipts).go();
        await _db.delete(_db.screenshotChecks).go();
        await _db.delete(_db.ledgerPayments).go();
        await _db.delete(_db.trackingGaps).go();
        await (_db.delete(_db.settings)
              ..where((t) => t.key.equals('install_id').not()))
            .go();
      });
    } finally {
      await _db.customStatement('PRAGMA foreign_keys = ON;');
    }
  }
}
