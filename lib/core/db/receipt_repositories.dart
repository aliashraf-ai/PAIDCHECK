/// `used_receipts` (PRD §6.3) and `conflicts` (§6.4).
library;

import 'package:drift/drift.dart';

import '../models/models.dart';
import 'database.dart';
import 'mappers.dart';

/// drift implementation of [UsedReceiptRepository].
class DriftUsedReceiptRepository implements UsedReceiptRepository {
  final PaidCheckDatabase _db;

  DriftUsedReceiptRepository(this._db);

  @override
  Future<Map<String, UsedReceipt>> all() async {
    final rows = await _db.select(_db.usedReceipts).get();
    return {for (final r in rows) r.receiptTid: usedReceiptFromRow(r)};
  }

  @override
  Future<UsedReceipt?> byTid(String tid) async {
    final row = await (_db.select(_db.usedReceipts)
          ..where((t) => t.receiptTid.equals(tid)))
        .getSingleOrNull();
    return row == null ? null : usedReceiptFromRow(row);
  }

  @override
  Future<void> add(UsedReceipt receipt) => _db.into(_db.usedReceipts).insert(
        UsedReceiptsCompanion.insert(
          receiptTid: receipt.receiptTid,
          checkId: receipt.checkId,
          source: receipt.source,
          usedAt: receipt.usedAt,
        ),
        mode: InsertMode.insertOrIgnore,
      );
}

/// drift implementation of [ConflictRepository].
class DriftConflictRepository implements ConflictRepository {
  final PaidCheckDatabase _db;

  DriftConflictRepository(this._db);

  @override
  Future<int> create({
    required int paymentId,
    required int existingCheckId,
    required int newCheckId,
    required int at,
  }) =>
      _db.into(_db.conflicts).insert(ConflictsCompanion.insert(
            paymentId: paymentId,
            checkAId: existingCheckId,
            checkBId: newCheckId,
            createdAt: at,
          ));

  @override
  Future<Conflict?> byId(int id) async {
    final row = await (_db.select(_db.conflicts)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : conflictFromRow(row);
  }

  @override
  Future<Conflict?> openFor(int paymentId) async {
    final row = await (_db.select(_db.conflicts)
          ..where((t) => t.paymentId.equals(paymentId) & t.resolvedAt.isNull()))
        .getSingleOrNull();
    return row == null ? null : conflictFromRow(row);
  }

  @override
  Stream<List<Conflict>> watchOpen() {
    final q = _db.select(_db.conflicts)..where((t) => t.resolvedAt.isNull());
    return q.watch().map((rows) => rows.map(conflictFromRow).toList());
  }

  @override
  Future<void> resolve(int id, ConflictResolution resolution, int at) async {
    final n = await (_db.update(_db.conflicts)..where((t) => t.id.equals(id)))
        .write(ConflictsCompanion(
      resolution: Value(resolution),
      resolvedAt: Value(at),
    ));
    if (n == 0) throw StateError('No conflict with id $id');
  }
}
