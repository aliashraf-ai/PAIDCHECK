/// Screenshot checks: all access to `screenshot_checks` (PRD §6.2).
library;

import 'package:drift/drift.dart';

import '../models/models.dart';
import 'database.dart';
import 'mappers.dart';

/// drift implementation of [CheckRepository].
class DriftCheckRepository implements CheckRepository {
  final PaidCheckDatabase _db;

  DriftCheckRepository(this._db);

  $ScreenshotChecksTable get _t => _db.screenshotChecks;

  @override
  Stream<List<ScreenshotCheck>> watchAll() {
    final q = _db.select(_t)..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    return q.watch().map((rows) => rows.map(checkFromRow).toList());
  }

  @override
  Future<ScreenshotCheck?> byId(int id) async {
    final row = await (_db.select(_t)..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : checkFromRow(row);
  }

  @override
  Future<int> insert(ScreenshotCheck check) => _db.into(_t).insert(
        ScreenshotChecksCompanion.insert(
          createdAt: check.createdAt,
          parentCheckId: Value(check.parentCheckId),
          counted: Value(check.counted),
          imageSha256: check.imageSha256,
          receiptNetwork: Value(check.receiptNetwork),
          receiptTid: Value(check.receiptTid),
          receiptAmountPaisa: Value(check.receiptAmountPaisa),
          receiptPayerName: Value(check.receiptPayerName),
          receiptPayerDigits: Value(check.receiptPayerDigits),
          receiptTime: Value(check.receiptTime),
          fieldsEdited: Value(check.fieldsEdited),
          verdict: check.verdict,
          verdictReason: Value(check.verdictReason?.code),
          holdDispatch: Value(check.holdDispatch),
          matchedPaymentId: Value(check.matchedPaymentId),
          candidatePaymentIds: Value(encodeIds(check.candidatePaymentIds)),
          status: Value(check.status),
          orderNote: Value(check.orderNote),
          lastEvaluatedAt: check.lastEvaluatedAt,
        ),
      );

  @override
  Future<void> updateVerdict(
    int id, {
    required Verdict verdict,
    required int at,
  }) =>
      _write(
        id,
        ScreenshotChecksCompanion(
          verdict: Value(verdict.code),
          verdictReason: Value(verdict.reason?.code),
          holdDispatch: Value(verdict.holdDispatch),
          matchedPaymentId: Value(verdict.matchedPaymentId),
          candidatePaymentIds: Value(encodeIds(verdict.candidatePaymentIds)),
          lastEvaluatedAt: Value(at),
        ),
      );

  @override
  Future<void> setStatus(
    int id,
    CheckStatus status, {
    int? matchedPaymentId,
    bool clearMatch = false,
  }) =>
      _write(
        id,
        ScreenshotChecksCompanion(
          status: Value(status),
          matchedPaymentId:
              clearMatch ? const Value(null) : Value.absentIfNull(matchedPaymentId),
        ),
      );

  @override
  Future<List<CheckSummary>> summaries() async {
    final rows = await _db.select(_t).get();
    return rows.map((r) => checkFromRow(r).toSummary()).toList();
  }

  @override
  Future<List<ScreenshotCheck>> openForReevaluation({required int createdSince}) async {
    final q = _db.select(_t)
      ..where((t) =>
          t.status.equalsValue(CheckStatus.open) &
          t.verdict.isInValues(
              [VerdictCode.noPaymentFound, VerdictCode.multipleCandidates]) &
          t.createdAt.isBiggerOrEqualValue(createdSince));
    return (await q.get()).map(checkFromRow).toList();
  }

  Future<void> _write(int id, ScreenshotChecksCompanion c) async {
    final n = await (_db.update(_t)..where((t) => t.id.equals(id))).write(c);
    if (n == 0) throw StateError('No check with id $id');
  }
}
