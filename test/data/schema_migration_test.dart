import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/core/db/database.dart';

/// PRD §6 column lists, in table order. The schema must match exactly.
const _prdColumns = <String, List<String>>{
  'ledger_payments': [
    'id', 'source_package', 'network', 'amount_paisa', 'transaction_id',
    'sender_name', 'sender_digits', 'received_at', 'ingested_at', 'status',
    'claimed_by_check_id', 'fulfilled_at', 'dedupe_key',
  ],
  'screenshot_checks': [
    'id', 'created_at', 'parent_check_id', 'counted', 'image_sha256',
    'receipt_network', 'receipt_tid', 'receipt_amount_paisa',
    'receipt_payer_name', 'receipt_payer_digits', 'receipt_time',
    'fields_edited', 'verdict', 'verdict_reason', 'hold_dispatch',
    'matched_payment_id', 'candidate_payment_ids', 'status', 'order_note',
    'last_evaluated_at',
  ],
  'used_receipts': ['receipt_tid', 'check_id', 'source', 'used_at'],
  'conflicts': [
    'id', 'payment_id', 'check_a_id', 'check_b_id', 'created_at',
    'resolved_at', 'resolution',
  ],
  'settings': ['key', 'value'],
};

/// The schema as shipped in v1, before `parent_check_id`, `counted` and
/// `hold_dispatch` existed.
const _v1Ddl = [
  '''CREATE TABLE ledger_payments (
    id INTEGER PRIMARY KEY AUTOINCREMENT, source_package TEXT NOT NULL,
    network TEXT NOT NULL, amount_paisa INTEGER NOT NULL, transaction_id TEXT,
    sender_name TEXT, sender_digits TEXT, received_at INTEGER NOT NULL,
    ingested_at INTEGER NOT NULL, status TEXT NOT NULL DEFAULT 'unclaimed',
    claimed_by_check_id INTEGER REFERENCES screenshot_checks (id),
    fulfilled_at INTEGER, dedupe_key TEXT NOT NULL UNIQUE)''',
  '''CREATE TABLE screenshot_checks (
    id INTEGER PRIMARY KEY AUTOINCREMENT, created_at INTEGER NOT NULL,
    image_sha256 TEXT NOT NULL, receipt_network TEXT, receipt_tid TEXT,
    receipt_amount_paisa INTEGER, receipt_payer_name TEXT,
    receipt_payer_digits TEXT, receipt_time INTEGER,
    fields_edited INTEGER NOT NULL DEFAULT 0 CHECK (fields_edited IN (0, 1)),
    verdict TEXT NOT NULL, verdict_reason TEXT,
    matched_payment_id INTEGER REFERENCES ledger_payments (id),
    candidate_payment_ids TEXT, status TEXT NOT NULL DEFAULT 'open',
    order_note TEXT, last_evaluated_at INTEGER NOT NULL)''',
  '''CREATE TABLE used_receipts (
    receipt_tid TEXT NOT NULL, check_id INTEGER NOT NULL REFERENCES screenshot_checks (id),
    source TEXT NOT NULL, used_at INTEGER NOT NULL, PRIMARY KEY (receipt_tid))''',
  '''CREATE TABLE conflicts (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    payment_id INTEGER NOT NULL REFERENCES ledger_payments (id),
    check_a_id INTEGER NOT NULL REFERENCES screenshot_checks (id),
    check_b_id INTEGER NOT NULL REFERENCES screenshot_checks (id),
    created_at INTEGER NOT NULL, resolved_at INTEGER, resolution TEXT)''',
  '''CREATE TABLE settings (key TEXT NOT NULL, value TEXT NOT NULL, PRIMARY KEY (key))''',
];

Future<List<String>> _columns(PaidCheckDatabase db, String table) async {
  final rows = await db.customSelect('PRAGMA table_info($table)').get();
  return rows.map((r) => r.read<String>('name')).toList();
}

void main() {
  group('schema matches PRD §6 exactly', () {
    late PaidCheckDatabase db;

    setUp(() => db = PaidCheckDatabase.forTesting(NativeDatabase.memory()));
    tearDown(() => db.close());

    for (final e in _prdColumns.entries) {
      test('${e.key} has exactly the PRD columns', () async {
        expect(await _columns(db, e.key), e.value);
      });
    }

    test('screenshot_checks has parent_check_id and counted (PRD §6.2)', () async {
      final cols = await _columns(db, 'screenshot_checks');
      expect(cols, containsAll(['parent_check_id', 'counted']));
    });

    test('dedupe_key is UNIQUE and the lookup indices exist', () async {
      final idx = (await db.customSelect("SELECT name FROM sqlite_master WHERE type='index'").get())
          .map((r) => r.read<String>('name'))
          .toSet();
      expect(idx, containsAll([
        'idx_ledger_received_at', 'idx_ledger_tid',
        'idx_checks_image_sha', 'idx_checks_status', 'idx_checks_created_at',
      ]));
      final unique = (await db.customSelect("PRAGMA index_list('ledger_payments')").get())
          .where((r) => r.read<int>('unique') == 1)
          .length;
      expect(unique, greaterThanOrEqualTo(1));
    });

    test('foreign keys are enforced', () async {
      final on = await db.customSelect('PRAGMA foreign_keys').getSingle();
      expect(on.read<int>('foreign_keys'), 1);
    });

    test('a fresh database seeds only the PRD defaults, and no local plan flags', () async {
      final keys = (await db.select(db.settings).get()).map((r) => r.key).toSet();
      expect(keys, {'ceiling_paisa', 'match_window_minutes', 'lookback_days', 'onboarding_complete', 'ledger_start_at'});
      expect(keys, isNot(contains('is_pro')));
    });
  });

  group('migration v1 -> v2 keeps data (no drop-and-recreate)', () {
    late PaidCheckDatabase db;

    setUp(() {
      final executor = NativeDatabase.memory(setup: (raw) {
        for (final sql in _v1Ddl) {
          raw.execute(sql);
        }
        raw.execute("INSERT INTO ledger_payments (source_package, network, amount_paisa, received_at, ingested_at, dedupe_key) "
            "VALUES ('com.x', 'jazzcash', 150000, 1000, 1001, 'com.x|T1')");
        raw.execute("INSERT INTO screenshot_checks (created_at, image_sha256, verdict, matched_payment_id, last_evaluated_at, status) "
            "VALUES (2000, 'abc', 'verifiedMatch', 1, 2001, 'fulfilled')");
        raw.execute("INSERT INTO used_receipts (receipt_tid, check_id, source, used_at) VALUES ('T1', 1, 'fulfilled', 2002)");
        raw.execute("INSERT INTO settings (key, value) VALUES ('ceiling_paisa', '700000'), ('is_pro', 'true'), "
            "('free_checks_this_week', '2'), ('week_reset_at', '9'), ('shop_name', 'Old Shop')");
        raw.execute('PRAGMA user_version = 1');
      });
      db = PaidCheckDatabase.forTesting(executor);
    });

    tearDown(() => db.close());

    test('existing rows survive with sensible defaults for the new columns', () async {
      final check = (await db.select(db.screenshotChecks).get()).single;
      expect(check.imageSha256, 'abc');
      expect(check.status.name, 'fulfilled');
      expect(check.matchedPaymentId, 1);
      expect(check.parentCheckId, isNull);
      expect(check.counted, isFalse);
      expect(check.holdDispatch, isFalse);

      final payment = (await db.select(db.ledgerPayments).get()).single;
      expect(payment.amountPaisa, 150000);
      final used = (await db.select(db.usedReceipts).get()).single;
      expect(used.receiptTid, 'T1');
    });

    test('user settings are kept; the retired local plan flags are removed', () async {
      final s = {for (final r in await db.select(db.settings).get()) r.key: r.value};
      expect(s['ceiling_paisa'], '700000');
      expect(s['shop_name'], 'Old Shop');
      expect(s.containsKey('is_pro'), isFalse);
      expect(s.containsKey('free_checks_this_week'), isFalse);
      expect(s.containsKey('week_reset_at'), isFalse);
    });

    test('the migrated schema equals a fresh v2 schema', () async {
      for (final e in _prdColumns.entries) {
        expect((await _columns(db, e.key)).toSet(), e.value.toSet(), reason: e.key);
      }
      final idx = (await db.customSelect("SELECT name FROM sqlite_master WHERE type='index' AND name LIKE 'idx_%'").get())
          .map((r) => r.read<String>('name'))
          .toSet();
      expect(idx, hasLength(5));
    });

    test('new columns work after migration and foreign keys still hold', () async {
      final id = await db.into(db.screenshotChecks).insert(ScreenshotChecksCompanion.insert(
            createdAt: 3000,
            imageSha256: 'def',
            verdict: (await db.select(db.screenshotChecks).get()).first.verdict,
            lastEvaluatedAt: 3001,
            parentCheckId: const Value(1),
            counted: const Value(true),
            holdDispatch: const Value(true),
          ));
      expect(id, greaterThan(1));
      final violations = await db.customSelect('PRAGMA foreign_key_check').get();
      expect(violations, isEmpty);
    });
  });
}
