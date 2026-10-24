/// Ledger repository — queries on ledger_payments (§6.1).
library;

import '../core/db/database.dart';
import '../core/db/tables.dart';
import '../core/models/models.dart';
import 'package:drift/drift.dart';

/// Repository for ledger payment queries.
class LedgerRepository {
  final PaidCheckDatabase _db;

  LedgerRepository(this._db);

  /// Get all payments as domain models for the matcher.
  Future<List<LedgerPayment>> getAllForMatching() async {
    final rows = await _db.getAllPayments();
    return rows.map(_toDomain).toList();
  }

  /// Get a single payment by ID.
  Future<LedgerPaymentRow?> getById(int id) async {
    return await (_db.select(_db.ledgerPayments)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  /// Update payment status to claimed.
  Future<void> claimPayment(int paymentId, int checkId) async {
    await (_db.update(_db.ledgerPayments)
          ..where((t) => t.id.equals(paymentId)))
        .write(LedgerPaymentsCompanion(
      status: const Value(PaymentStatus.claimed),
      claimedByCheckId: Value(checkId),
    ));
  }

  /// Update payment status to fulfilled.
  Future<void> fulfillPayment(int paymentId, int fulfilledAt) async {
    await (_db.update(_db.ledgerPayments)
          ..where((t) => t.id.equals(paymentId)))
        .write(LedgerPaymentsCompanion(
      status: const Value(PaymentStatus.fulfilled),
      fulfilledAt: Value(fulfilledAt),
    ));
  }

  /// Release a claim (for cancelled orders, §9.4).
  Future<void> releasePayment(int paymentId) async {
    await (_db.update(_db.ledgerPayments)
          ..where((t) => t.id.equals(paymentId)))
        .write(const LedgerPaymentsCompanion(
      status: Value(PaymentStatus.unclaimed),
      claimedByCheckId: Value(null),
    ));
  }

  /// Convert a DB row to a domain model.
  LedgerPayment _toDomain(LedgerPaymentRow row) {
    return LedgerPayment(
      id: row.id,
      sourcePackage: row.sourcePackage,
      network: row.network.toDbString(),
      amountPaisa: row.amountPaisa,
      transactionId: row.transactionId,
      senderName: row.senderName,
      senderDigits: row.senderDigits,
      receivedAt: row.receivedAt,
      status: row.status.name,
      claimedByCheckId: row.claimedByCheckId,
    );
  }
}
