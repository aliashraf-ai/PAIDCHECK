import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/core/db/database.dart';
import 'package:paidcheck/core/db/lifecycle_repository.dart';
import 'package:paidcheck/core/db/tracking_gap_repository.dart';
import 'package:paidcheck/core/models/models.dart';
import 'package:paidcheck/core/time.dart';
import 'package:paidcheck/core/tracking.dart';
import 'package:paidcheck/matcher/matcher.dart';
import 'package:paidcheck/state/tracking_providers.dart';

const _h = Span.hour;
const _t = 100 * Span.day;

class _MemoryGaps implements TrackingGapRepository {
  final List<TrackingGap> rows = [];
  int healthy = 0;

  @override
  Future<List<TrackingGap>> all() async => [...rows];
  @override
  Future<TrackingGap?> open() async => rows.where((g) => g.isOpen).firstOrNull;
  @override
  Future<void> start(int startAt) async => rows.add(TrackingGap(id: rows.length + 1, startAt: startAt));
  @override
  Future<void> end(int id, int endAt) async {
    final i = rows.indexWhere((g) => g.id == id);
    rows[i] = TrackingGap(id: id, startAt: rows[i].startAt, endAt: endAt);
  }

  @override
  Future<void> addClosed(int startAt, int endAt) async =>
      rows.add(TrackingGap(id: rows.length + 1, startAt: startAt, endAt: endAt));
  @override
  Future<int> lastHealthyAt() async => healthy;
  @override
  Future<void> markHealthy(int at) async => healthy = at;
}

class _Probe implements ListenerProbe {
  ListenerSnapshot snapshot;
  int rebinds = 0;
  _Probe(this.snapshot);
  @override
  Future<ListenerSnapshot> read() async => snapshot;
  @override
  Future<void> requestRebind() async => rebinds++;
}

GapAction plan(ListenerSnapshot s, {TrackingGap? open, int healthy = 0, int ledgerStart = 0}) =>
    planGapUpdate(snapshot: s, openGap: open, lastHealthyAt: healthy, ledgerStartAt: ledgerStart, now: _t);

const _matchSettings = MatcherSettings(ceilingPaisa: 500000, windowMs: 15 * Span.minute, lookbackMs: 7 * Span.day);

Verdict verdictFor(ReceiptFields r, {List<TrackingGap> gaps = const [], List<LedgerPayment> ledger = const [], int start = 0}) =>
    match(
      receipt: r,
      imageSha256: 'x',
      ledger: ledger,
      usedReceipts: const {},
      priorChecks: const [],
      ledgerStartAt: start,
      now: _t,
      settings: _matchSettings,
      gaps: gaps,
    );

LedgerPayment payment(int id, String pkg, int at) => LedgerPayment(
      id: id,
      sourcePackage: pkg,
      network: PaymentNetwork.jazzcash,
      amountPaisa: 100000,
      transactionId: 'T$id',
      senderName: 'ali',
      receivedAt: at,
    );

void main() {
  test('1 · gaps open when the listener goes down, close when it is back, and a rebind is tried first', () async {
    // Reported down: the gap starts at the disconnect.
    const down = ListenerSnapshot(accessOn: false, connected: false, lastConnectedAt: _t - 10 * _h, lastDisconnectedAt: _t - 5 * _h);
    expect((plan(down) as OpenGap).startAt, _t - 5 * _h);

    // Killed silently (no disconnect stamp): starts at the last proof of life.
    const killed = ListenerSnapshot(
        accessOn: true, connected: false, lastConnectedAt: _t - 10 * _h, lastPaymentSeenAt: _t - 3 * _h);
    expect((plan(killed, healthy: _t - 4 * _h) as OpenGap).startAt, _t - 3 * _h);

    // No evidence at all: since setup, or nothing if never set up.
    const never = ListenerSnapshot(accessOn: false, connected: false);
    expect((plan(never, ledgerStart: _t - 2 * _h) as OpenGap).startAt, _t - 2 * _h);
    expect(plan(never), isA<NoGapChange>());

    // Already open: no second gap.
    expect(plan(down, open: const TrackingGap(id: 1, startAt: _t - 5 * _h)), isA<NoGapChange>());

    // Back: close at the reconnect time.
    const back = ListenerSnapshot(accessOn: true, connected: true, lastConnectedAt: _t - _h, lastDisconnectedAt: _t - 5 * _h);
    final close = plan(back, open: const TrackingGap(id: 1, startAt: _t - 5 * _h)) as CloseGap;
    expect((close.id, close.endAt), (1, _t - _h));

    // Went down and came back while the app was not looking: recorded after the fact.
    final missed = plan(back, healthy: _t - 8 * _h) as RecordClosedGap;
    expect((missed.startAt, missed.endAt), (_t - 5 * _h, _t - _h));
    expect(plan(back, healthy: _t - _h), isA<NoGapChange>(), reason: 'app saw it healthy after the disconnect');
    expect(plan(const ListenerSnapshot(accessOn: true, connected: true, lastConnectedAt: _t - 2 * _h)), isA<NoGapChange>());

    // The monitor: access on but not bound → one rebind request, then the gap is recorded.
    final gaps = _MemoryGaps();
    final probe = _Probe(killed);
    final monitor = TrackingMonitor(
      probe: probe,
      gaps: gaps,
      clock: FixedClock(_t),
      ledgerStartAt: () async => 0,
      wait: Duration.zero,
    );
    await monitor.check();
    await monitor.check();
    expect(probe.rebinds, 2);
    expect(gaps.rows.map((g) => (g.startAt, g.endAt)), [(_t - 3 * _h, null)], reason: 'one open gap, not two');
    expect(gaps.healthy, 0);

    probe.snapshot = const ListenerSnapshot(accessOn: true, connected: true, lastConnectedAt: _t - 1 * _h);
    await monitor.check();
    expect(probe.rebinds, 2, reason: 'no rebind when it is working');
    expect(gaps.rows.single.endAt, _t - _h);
    expect(gaps.healthy, _t);
  });

  test('2 · matcher: a receipt time inside a gap is Predates Ledger (verify manually), never No Payment Found', () {
    const w = 15 * Span.minute;
    ReceiptFields at(int? time) => ReceiptFields(
        network: PaymentNetwork.jazzcash, tid: 'T1', amountPaisa: 100000, payerName: 'ali', receiptTime: time);
    final t = _t - 10 * Span.minute;
    const gapPredates = Verdict(code: VerdictCode.predatesLedger, reason: VerdictReason.trackingGap);

    expect(verdictFor(at(t), gaps: [TrackingGap(id: 1, startAt: t - 20 * Span.minute, endAt: t + Span.minute)]), gapPredates);
    // Inclusive at the edges of the match window; one millisecond further is outside.
    expect(verdictFor(at(t), gaps: [TrackingGap(id: 1, startAt: 0, endAt: t - w)]), gapPredates);
    expect(verdictFor(at(t), gaps: [TrackingGap(id: 1, startAt: 0, endAt: t - w - 1)]).code, VerdictCode.noPaymentFound);
    expect(verdictFor(at(t), gaps: [TrackingGap(id: 1, startAt: t + w)]), gapPredates, reason: 'open gap');
    expect(verdictFor(at(t), gaps: [TrackingGap(id: 1, startAt: t + w + 1)]).code, VerdictCode.noPaymentFound);

    // No gaps, or a gap elsewhere: unchanged.
    expect(verdictFor(at(t)).code, VerdictCode.noPaymentFound);
    // A payment that WAS recorded still wins over the gap.
    expect(
      verdictFor(at(t), gaps: [TrackingGap(id: 1, startAt: 0)], ledger: [payment(1, 'a', t + Span.minute)]).code,
      VerdictCode.verifiedMatch,
    );
    // Receipt without a time is never judged against gaps, even an open one: plainly No Payment Found.
    expect(verdictFor(at(null), gaps: [TrackingGap(id: 1, startAt: _t - Span.minute)]).code, VerdictCode.noPaymentFound);
    expect(verdictFor(at(null), gaps: [TrackingGap(id: 1, startAt: 0)]).code, VerdictCode.noPaymentFound);
    expect(verdictFor(at(null), gaps: [TrackingGap(id: 1, startAt: 0, endAt: _t - 2 * w)]).code, VerdictCode.noPaymentFound);
    // Before setup keeps its own reason.
    expect(verdictFor(at(t), gaps: [TrackingGap(id: 1, startAt: 0)], start: _t), const Verdict(code: VerdictCode.predatesLedger));
  });

  test('3 · tracking_gaps: v3→v4 migration, one open gap at a time, retention, and delete-all', () async {
    final v3 = PaidCheckDatabase.forTesting(
      NativeDatabase.memory(setup: (raw) => raw.execute('PRAGMA user_version = 3')),
    );
    final cols = (await v3.customSelect("SELECT name FROM pragma_table_info('tracking_gaps')").get())
        .map((r) => r.read<String>('name'))
        .toList();
    expect(cols, ['id', 'start_at', 'end_at']);
    await v3.close();

    final db = PaidCheckDatabase.forTesting(NativeDatabase.memory());
    final repo = DriftTrackingGapRepository(db);
    final life = DriftLifecycleRepository(db);
    const now = 1000 * Span.day;

    await repo.start(now - 400 * Span.day);
    await repo.start(now - 399 * Span.day); // ignored: one is already open
    expect((await repo.all()).length, 1);
    await repo.end((await repo.open())!.id, now - 390 * Span.day);
    expect(await repo.open(), isNull);
    await repo.addClosed(now - 20 * Span.day, now - 19 * Span.day);
    await repo.start(now - Span.hour);
    expect((await repo.all()).map((g) => g.endAt == null), [false, false, true]);

    await repo.markHealthy(now);
    expect(await repo.lastHealthyAt(), now);

    await life.purgeExpired(now: now); // 180-day retention
    expect((await repo.all()).map((g) => g.startAt), [now - 20 * Span.day, now - Span.hour]);

    await life.deleteAll();
    expect(await repo.all(), isEmpty);
    expect(await repo.lastHealthyAt(), 0);
    await db.close();
  });

  test('5 · gap hygiene: blips under 60 s and duplicates are ignored, and the startup probe logs nothing', () async {
    // Pure filter: short closed gap and a duplicate are dropped, an open gap stays.
    final gaps = meaningfulGaps([
      const TrackingGap(id: 1, startAt: 1000000, endAt: 1000000 + minGapMs - 1),
      const TrackingGap(id: 2, startAt: 2000000, endAt: 2000000 + minGapMs),
      const TrackingGap(id: 3, startAt: 2000000, endAt: 2000000 + minGapMs),
      const TrackingGap(id: 4, startAt: 5000000),
    ]);
    expect(gaps.map((g) => g.id), [2, 4]);

    // A down-and-back stretch under a minute is not recorded after the fact.
    const blip = ListenerSnapshot(accessOn: true, connected: true, lastConnectedAt: _t - 10 * Span.minute + 30000, lastDisconnectedAt: _t - 10 * Span.minute);
    expect(plan(blip, healthy: _t - 20 * Span.minute), isA<NoGapChange>());

    // Stored rows: the same closed gap twice is one row, and an old short row no longer counts.
    final db = PaidCheckDatabase.forTesting(NativeDatabase.memory());
    final repo = DriftTrackingGapRepository(db);
    await repo.addClosed(1000000, 1000000 + 10 * Span.minute);
    await repo.addClosed(1000000, 1000000 + 10 * Span.minute);
    await repo.addClosed(9000000, 9000000); // zero length
    expect((await repo.all()).map((g) => g.startAt), [1000000]);
    expect(await db.customSelect('SELECT COUNT(*) AS n FROM tracking_gaps').map((r) => r.read<int>('n')).getSingle(), 2);
    await db.close();

    // First probe after launch, service not bound yet: no gap. The next probe, still down, records it.
    const unbound = ListenerSnapshot(accessOn: true, connected: false, lastConnectedAt: _t - 3 * _h);
    final mem = _MemoryGaps();
    final monitor = TrackingMonitor(
      probe: _Probe(unbound),
      gaps: mem,
      clock: FixedClock(_t),
      ledgerStartAt: () async => 0,
      wait: Duration.zero,
    );
    await monitor.check();
    expect(mem.rows, isEmpty);
    await monitor.check();
    expect(mem.rows.single.startAt, _t - 3 * _h, reason: 'still starts at the last proof of life');

    // Access switched off at launch is a real gap and is logged at once.
    final off = _MemoryGaps();
    await TrackingMonitor(
      probe: _Probe(const ListenerSnapshot(accessOn: false, connected: false, lastConnectedAt: _t - _h)),
      gaps: off,
      clock: FixedClock(_t),
      ledgerStartAt: () async => 0,
      wait: Duration.zero,
    ).check();
    expect(off.rows, hasLength(1));
  });

  test('4 · silent wallets: posted before, quiet for 3+ days, still enabled', () {
    const now = _t;
    final payments = [
      payment(1, 'quiet', now - 4 * Span.day),
      payment(2, 'quiet', now - 9 * Span.day),
      payment(3, 'recent', now - 2 * Span.day),
      payment(4, 'edge', now - 3 * Span.day),
      payment(5, 'justUnder', now - 3 * Span.day + 1),
      payment(6, 'disabled', now - 10 * Span.day),
    ];
    final out = silentWallets(
      payments: payments,
      enabledPackages: ['quiet', 'recent', 'edge', 'justUnder', 'neverPosted'],
      now: now,
    );
    expect(out.map((w) => w.package), ['quiet', 'edge'], reason: 'oldest first; a wallet that never posted is not reported');
    expect(out.first.lastPaymentAt, now - 4 * Span.day, reason: 'its newest payment, not the old one');
    expect(silentWallets(payments: const [], enabledPackages: ['quiet'], now: now), isEmpty);
  });
}
