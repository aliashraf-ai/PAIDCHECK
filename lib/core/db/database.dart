/// PaidCheck database (paidcheck.db), Dart-owned via drift (PRD §4, §5).
///
/// WAL mode, foreign keys on. Single writer: only Dart writes here; Kotlin
/// writes only to `pc_inbox.db`. Nothing outside `lib/core/db/` and
/// `lib/ledger/` may import this file: the rest of the app goes through
/// repositories.
library;

import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/enums.dart';
import 'tables.dart';

part 'database.g.dart';

@DriftDatabase(tables: [
  LedgerPayments,
  ScreenshotChecks,
  UsedReceipts,
  Conflicts,
  Settings,
  FreeUsage,
  TrackingGaps,
])
class PaidCheckDatabase extends _$PaidCheckDatabase {
  PaidCheckDatabase() : super(_openConnection());

  /// For testing: allow injecting a custom executor.
  PaidCheckDatabase.forTesting(super.e);

  /// v1: initial schema. v2: `screenshot_checks.parent_check_id`, `counted`,
  /// `hold_dispatch` (PRD §6.2), lookup indices, and removal of the local
  /// plan flags that licensing (§13) must not keep in plain settings.
  /// v3: `free_usage` (free checks used per week).
  /// v4: `tracking_gaps` (periods when notification tracking was down).
  @override
  int get schemaVersion => 4;

  static const _defaultSettings = {
    'ceiling_paisa': '500000', // Rs 5,000
    'match_window_minutes': '15',
    'lookback_days': '7',
    'onboarding_complete': 'false',
    'ledger_start_at': '0',
  };

  /// Keys written by schema v1 that no longer exist. Pro status and free
  /// checks are decided by signed license tokens only (§13.1), never by a
  /// local setting.
  static const _removedSettings = [
    'is_pro',
    'free_checks_this_week',
    'week_reset_at',
  ];

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          for (final e in _defaultSettings.entries) {
            await into(settings).insert(SettingRow(key: e.key, value: e.value));
          }
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.addColumn(screenshotChecks, screenshotChecks.parentCheckId);
            await m.addColumn(screenshotChecks, screenshotChecks.counted);
            await m.addColumn(screenshotChecks, screenshotChecks.holdDispatch);
            await m.createIndex(idxLedgerReceivedAt);
            await m.createIndex(idxLedgerTid);
            await m.createIndex(idxChecksImageSha);
            await m.createIndex(idxChecksStatus);
            await m.createIndex(idxChecksCreatedAt);
            await (delete(settings)..where((t) => t.key.isIn(_removedSettings)))
                .go();
          }
          if (from < 3) {
            await m.createTable(freeUsage);
          }
          if (from < 4) {
            await m.createTable(trackingGaps);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON;');
        },
      );

}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'paidcheck.db'));
    return NativeDatabase.createInBackground(
      file,
      setup: (db) {
        // WAL (§4) and foreign keys.
        db.execute('PRAGMA journal_mode=WAL;');
        db.execute('PRAGMA foreign_keys = ON;');
      },
    );
  });
}
