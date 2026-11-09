/// Ledger repository: all access to `ledger_payments` (PRD §6.1).
library;

import 'package:drift/drift.dart';

import '../core/db/database.dart';
import '../core/db/mappers.dart';
import '../core/models/models.dart';

/// A notification without a TID, re-posted within this long, is the same payment.
const repostWindowMs = 2 * 60 * 1000;

/// drift implementation of [LedgerRepository].
class DriftLedgerRepository implements LedgerRepository {
  final PaidCheckDatabase _db;

  DriftLedgerRepository(this._db);

  $LedgerPaymentsTable get _t => _db.ledgerPayments;

  @override
  Stream<List<LedgerPayment>> watchAll() {
    final q = _db.select(_t)..orderBy([(t) => OrderingTerm.desc(t.receivedAt)]);
    return q.watch().map((rows) => rows.map(paymentFromRow).toList());
  }

  @override
  Future<List<LedgerPayment>> receivedSince(int receivedAt) async {
    final q = _db.select(_t)
      ..where((t) => t.receivedAt.isBiggerOrEqualValue(receivedAt))
      ..orderBy([
        (t) => OrderingTerm.asc(t.receivedAt),
        (t) => OrderingTerm.asc(t.id),
      ]);
    return (await q.get()).map(paymentFromRow).toList();
  }

  @override
  Future<List<LedgerPayment>> all() async {
    final q = _db.select(_t)..orderBy([(t) => OrderingTerm.asc(t.id)]);
    return (await q.get()).map(paymentFromRow).toList();
  }

  @override
  Future<LedgerPayment?> byId(int id) async {
    final row =
        await (_db.select(_t)..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : paymentFromRow(row);
  }

  /// Real failures (disk full, locked database) are NOT swallowed: the
  /// caller must see them so the inbox row is not acknowledged and lost.
  @override
  Future<bool> insertIfNew(PaymentDraft draft) => _db.transaction(() async {
        final existing = await (_db.select(_t)
              ..where((t) => t.dedupeKey.equals(draft.dedupeKey)))
            .getSingleOrNull();
        if (existing != null) return false;

        // No TID: Android can re-post the same notification with a new post time. The same
        // package, amount and sender name within two minutes is one payment.
        final name = draft.senderName;
        if (draft.transactionId == null && name != null) {
          final near = await (_db.select(_t)
                ..where((t) =>
                    t.sourcePackage.equals(draft.sourcePackage) &
                    t.amountPaisa.equals(draft.amountPaisa) &
                    t.senderName.equals(name) &
                    t.transactionId.isNull() &
                    t.receivedAt.isBetweenValues(
                      draft.receivedAt - repostWindowMs,
                      draft.receivedAt + repostWindowMs,
                    ))
                ..limit(1))
              .get();
          if (near.isNotEmpty) return false;
        }

        await _db.into(_t).insert(LedgerPaymentsCompanion.insert(
              sourcePackage: draft.sourcePackage,
              network: draft.network,
              amountPaisa: draft.amountPaisa,
              transactionId: Value(draft.transactionId),
              senderName: Value(draft.senderName),
              senderDigits: Value(draft.senderDigits),
              receivedAt: draft.receivedAt,
              ingestedAt: draft.ingestedAt,
              dedupeKey: draft.dedupeKey,
            ));
        return true;
      });

  @override
  Future<void> claim(int paymentId, int checkId) => _update(
        paymentId,
        LedgerPaymentsCompanion(
          status: const Value(PaymentStatus.claimed),
          claimedByCheckId: Value(checkId),
        ),
      );

  @override
  Future<void> fulfill(int paymentId, int at) => _update(
        paymentId,
        LedgerPaymentsCompanion(
          status: const Value(PaymentStatus.fulfilled),
          fulfilledAt: Value(at),
        ),
      );

  @override
  Future<void> release(int paymentId) => _update(
        paymentId,
        const LedgerPaymentsCompanion(
          status: Value(PaymentStatus.unclaimed),
          claimedByCheckId: Value(null),
        ),
      );

  Future<void> _update(int id, LedgerPaymentsCompanion c) async {
    final n = await (_db.update(_t)..where((t) => t.id.equals(id))).write(c);
    if (n == 0) throw StateError('No payment with id $id');
  }
}
