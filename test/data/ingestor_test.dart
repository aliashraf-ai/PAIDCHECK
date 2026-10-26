import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/bridge/inbox_port.dart';
import 'package:paidcheck/core/db/database.dart';
import 'package:paidcheck/core/models/models.dart';
import 'package:paidcheck/core/time.dart';
import 'package:paidcheck/ledger/inbox_ingestor.dart';
import 'package:paidcheck/ledger/ledger_repository.dart';

class FakeInbox implements InboxPort {
  List<Map<String, dynamic>> rows = [];
  final acked = <int>[];
  int drains = 0;
  Completer<void>? gate;
  final controller = StreamController<void>.broadcast();

  @override
  Future<List<Map<String, dynamic>>> drain() async {
    drains++;
    if (gate != null) await gate!.future;
    return rows;
  }

  @override
  Future<void> ack(List<int> ids) async => acked.addAll(ids);

  @override
  Stream<void> get updates => controller.stream;
}

/// A ledger whose Nth insert fails, to prove nothing is acked on failure.
class FlakyLedger extends DriftLedgerRepository {
  FlakyLedger(super.db, {required this.failOn});
  final int failOn;
  int calls = 0;

  @override
  Future<bool> insertIfNew(PaymentDraft draft) {
    if (++calls == failOn) throw StateError('disk full');
    return super.insertIfNew(draft);
  }
}

Map<String, dynamic> row(int id, String tid, {String amount = '1,500', Object? at = 1700000000000}) => {
      'id': id,
      'source_package': 'com.x',
      'network': 'jazzcash',
      'amount_raw': amount,
      'transaction_id': tid,
      'sender_name': 'Ali Khan',
      'sender_digits': null,
      'received_at': at,
      'rule_id': 'r',
    };

void main() {
  late PaidCheckDatabase db;
  late LedgerRepository ledger;
  late FakeInbox inbox;

  setUp(() {
    db = PaidCheckDatabase.forTesting(NativeDatabase.memory());
    ledger = DriftLedgerRepository(db);
    inbox = FakeInbox();
  });
  tearDown(() async {
    await inbox.controller.close();
    await db.close();
  });

  InboxIngestor ingestor([LedgerRepository? l, Clock? clock]) =>
      InboxIngestor(inbox: inbox, ledger: l ?? ledger, clock: clock ?? FixedClock(5555));

  test('stores ingestedAt from the injected clock, not the system clock', () async {
    inbox.rows = [row(1, 'A1')];
    await ingestor().drain();
    final rows = await db.select(db.ledgerPayments).get();
    expect(rows.single.ingestedAt, 5555);
  });

  test('an empty inbox is a no-op and acks nothing', () async {
    expect(await ingestor().drain(), 0);
    expect(inbox.acked, isEmpty);
  });

  test('a failure mid-batch acks only what committed, and the error is not hidden', () async {
    inbox.rows = [row(1, 'A1'), row(2, 'A2'), row(3, 'A3')];
    final flaky = FlakyLedger(db, failOn: 2);
    await expectLater(ingestor(flaky).drain(), throwsStateError);
    expect(inbox.acked, [1], reason: 'rows 2 and 3 must stay in the inbox to be retried');
    expect((await ledger.all()).map((p) => p.transactionId), ['A1']);

    // Next drain (no more failures) picks up the rest.
    inbox.acked.clear();
    inbox.rows = [row(2, 'A2'), row(3, 'A3')];
    expect(await ingestor().drain(), 2);
    expect(inbox.acked, [2, 3]);
  });

  test('a failure on the very first row acks nothing at all', () async {
    inbox.rows = [row(1, 'A1')];
    await expectLater(ingestor(FlakyLedger(db, failOn: 1)).drain(), throwsStateError);
    expect(inbox.acked, isEmpty);
    expect(await ledger.all(), isEmpty);
  });

  test('rows that cannot become payments are dropped and acked, valid ones still land', () async {
    inbox.rows = [
      row(1, 'A1', amount: 'garbage'),
      row(2, 'A2', amount: '0'),
      {...row(3, 'A3'), 'received_at': 'not a number'},
      {...row(4, 'A4'), 'source_package': null},
      row(5, 'A5'),
    ];
    expect(await ingestor().drain(), 1);
    expect(inbox.acked, [1, 2, 3, 4, 5]);
    expect((await ledger.all()).map((p) => p.transactionId), ['A5']);
  });

  test('a row without an id is skipped (it cannot be acknowledged)', () async {
    inbox.rows = [
      {...row(1, 'A1'), 'id': null},
      row(2, 'A2'),
    ];
    expect(await ingestor().drain(), 1);
    expect(inbox.acked, [2]);
  });

  test('numbers arriving as doubles from the channel are accepted', () async {
    inbox.rows = [row(1, 'A1', at: 1700000000000.0)];
    expect(await ingestor().drain(), 1);
  });

  test('extra fields on a row (a balance, raw text) never reach the ledger', () async {
    inbox.rows = [
      {...row(1, 'A1'), 'balance': 'Rs 98,765', 'raw_text': 'Avl Bal Rs 98,765'},
    ];
    await ingestor().drain();
    final dump = (await db.select(db.ledgerPayments).get()).map((r) => r.toString()).join();
    expect(dump, isNot(contains('98,765')));
    expect(dump, isNot(contains('Avl')));
  });

  test('draining twice is idempotent', () async {
    inbox.rows = [row(1, 'A1')];
    expect(await ingestor().drain(), 1);
    inbox.rows = [row(2, 'A1')];
    expect(await ingestor().drain(), 0);
    expect(await ledger.all(), hasLength(1));
    expect(inbox.acked, [1, 2]);
  });

  test('overlapping drains share one run', () async {
    inbox.rows = [row(1, 'A1')];
    inbox.gate = Completer<void>();
    final i = ingestor();
    final a = i.drain();
    final b = i.drain();
    inbox.gate!.complete();
    expect(await a, 1);
    expect(await b, 1);
    expect(inbox.drains, 1);
    // A later drain starts a fresh run.
    inbox.gate = null;
    await i.drain();
    expect(inbox.drains, 2);
  });

  test('inboxUpdated events trigger a drain', () async {
    inbox.rows = [row(1, 'A1')];
    final done = Completer<int>();
    ingestor().startListening(onDrained: done.complete);
    inbox.controller.add(null);
    expect(await done.future.timeout(const Duration(seconds: 2)), 1);
  });

  test('stopListening stops draining', () async {
    final i = ingestor();
    i.startListening();
    i.stopListening();
    inbox.rows = [row(1, 'A1')];
    inbox.controller.add(null);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(inbox.drains, 0);
  });
}
