/// PaidCheck database (paidcheck.db) — Dart-owned via drift (§4, §5).
///
/// WAL mode enabled. Single writer: only Dart writes to this DB.
/// Kotlin writes only to pc_inbox.db (separate file).
library;

import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import '../models/enums.dart';
import 'tables.dart';

part 'database.g.dart';

@DriftDatabase(tables: [
  LedgerPayments,
  ScreenshotChecks,
  UsedReceipts,
  Conflicts,
  Settings,
])
class PaidCheckDatabase extends _$PaidCheckDatabase {
  PaidCheckDatabase() : super(_openConnection());

  /// For testing: allow injecting a custom executor.
  PaidCheckDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();

          // Insert default settings (§11)
          await into(settings).insert(
            const SettingRow(key: 'ceiling_paisa', value: '500000'),
          ); // Rs 5,000
          await into(settings).insert(
            const SettingRow(key: 'match_window_minutes', value: '15'),
          );
          await into(settings).insert(
            const SettingRow(key: 'lookback_days', value: '7'),
          );
          await into(settings).insert(
            const SettingRow(key: 'onboarding_complete', value: 'false'),
          );
          await into(settings).insert(
            const SettingRow(key: 'ledger_start_at', value: '0'),
          );
          await into(settings).insert(
            const SettingRow(key: 'free_checks_this_week', value: '0'),
          );
          await into(settings).insert(
            const SettingRow(key: 'week_reset_at', value: '0'),
          );
          await into(settings).insert(
            const SettingRow(key: 'is_pro', value: 'false'),
          );
        },
        onUpgrade: (Migrator m, int from, int to) async {
          // Future migrations go here
        },
        beforeOpen: (details) async {
          // Enable foreign keys
          await customStatement('PRAGMA foreign_keys = ON;');
        },
      );

  /// Delete all PaidCheck data (PRD 6.8): every table, and settings except
  /// `install_id`. Foreign keys are switched off so the circular
  /// payment <-> check references don't block the wipe.
  Future<void> wipeAll() async {
    await customStatement('PRAGMA foreign_keys = OFF;');
    try {
      await transaction(() async {
        await delete(conflicts).go();
        await delete(usedReceipts).go();
        await delete(screenshotChecks).go();
        await delete(ledgerPayments).go();
        await (delete(settings)..where((t) => t.key.equals('install_id').not()))
            .go();
      });
    } finally {
      await customStatement('PRAGMA foreign_keys = ON;');
    }
  }

  // ─── Settings helpers ───

  Future<String?> getSetting(String key) async {
    final row = await (select(settings)..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> setSetting(String key, String value) async {
    await into(settings).insertOnConflictUpdate(
      SettingRow(key: key, value: value),
    );
  }

  Future<int> getSettingInt(String key, int defaultValue) async {
    final v = await getSetting(key);
    return v != null ? (int.tryParse(v) ?? defaultValue) : defaultValue;
  }

  Future<bool> getSettingBool(String key, {bool defaultValue = false}) async {
    final v = await getSetting(key);
    return v == 'true';
  }

  // ─── Ledger helpers ───

  /// Insert a payment with deduplication (§7.4).
  /// Returns true if inserted, false if duplicate.
  Future<bool> insertLedgerPayment(LedgerPaymentsCompanion payment) async {
    try {
      await into(ledgerPayments).insert(payment);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Get all payments for matching.
  Future<List<LedgerPaymentRow>> getAllPayments() {
    return select(ledgerPayments).get();
  }

  /// Get payments within a time window.
  Future<List<LedgerPaymentRow>> getPaymentsInWindow(int from, int to) {
    return (select(ledgerPayments)
          ..where((t) =>
              t.receivedAt.isBiggerOrEqualValue(from) &
              t.receivedAt.isSmallerOrEqualValue(to)))
        .get();
  }

  // ─── Used receipts helpers ───

  /// Get all used receipts as a map (§9.2).
  Future<Map<String, UsedReceiptRow>> getUsedReceiptsMap() async {
    final rows = await select(usedReceipts).get();
    return {for (final r in rows) r.receiptTid: r};
  }

  // ─── Check helpers ───

  /// Get checks for recheck evaluation (§7.4).
  Future<List<ScreenshotCheckRow>> getOpenChecksForReeval(
      int matchWindowPlusExtraMs) async {
    final cutoff =
        DateTime.now().toUtc().millisecondsSinceEpoch - matchWindowPlusExtraMs;
    return (select(screenshotChecks)
          ..where((t) =>
              (t.verdict.equalsValue(VerdictCode.noPaymentFound) |
                  t.verdict.equalsValue(VerdictCode.multipleCandidates)) &
              t.status.equalsValue(CheckStatus.open) &
              t.createdAt.isBiggerOrEqualValue(cutoff)))
        .get();
  }

  /// Get all checks as summaries for matching (§9.2).
  Future<List<ScreenshotCheckRow>> getAllChecks() {
    return select(screenshotChecks).get();
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'paidcheck.db'));
    return NativeDatabase.createInBackground(
      file,
      setup: (db) {
        // Enable WAL mode (§4) and foreign keys
        db.execute('PRAGMA journal_mode=WAL;');
        db.execute('PRAGMA foreign_keys = ON;');
      },
    );
  });
}
