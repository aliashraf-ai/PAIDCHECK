import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/core/models/models.dart';
import 'package:paidcheck/core/time.dart';
import 'package:paidcheck/matcher/matcher.dart';

const _now = 100 * Span.day;
const _window = 15 * Span.minute;
const _settings = MatcherSettings(
  ceilingPaisa: 500000,
  windowMs: _window,
  lookbackMs: 7 * Span.day,
);

LedgerPayment pay(
  int id, {
  String? tid,
  int amount = 150000,
  String? name = 'ayesha khan',
  String? digits,
  int? at,
  PaymentStatus status = PaymentStatus.unclaimed,
  int? claimedBy,
  PaymentNetwork network = PaymentNetwork.jazzcash,
}) =>
    LedgerPayment(
      id: id,
      sourcePackage: 'p',
      network: network,
      amountPaisa: amount,
      transactionId: tid,
      senderName: name,
      senderDigits: digits,
      receivedAt: at ?? _now - 12 * Span.minute,
      status: status,
      claimedByCheckId: claimedBy,
    );

/// A receipt with a TID, amount, name and a time 10 minutes ago.
ReceiptFields receipt({
  Object? tid = 'T1',
  Object? amount = 150000,
  Object? name = 'ayesha khan',
  Object? digits,
  Object? time = 'default',
  PaymentNetwork? network = PaymentNetwork.jazzcash,
}) =>
    ReceiptFields(
      network: network,
      tid: tid as String?,
      amountPaisa: amount as int?,
      payerName: name as String?,
      payerDigits: digits as String?,
      receiptTime: time == 'default' ? _now - 10 * Span.minute : time as int?,
    );

Verdict run(
  ReceiptFields r, {
  List<LedgerPayment> ledger = const [],
  Map<String, UsedReceipt> used = const {},
  List<CheckSummary> prior = const [],
  String sha = 'img',
  int start = _now - 30 * Span.day,
  int? self,
  MatcherSettings s = _settings,
}) =>
    match(
      receipt: r,
      imageSha256: sha,
      ledger: ledger,
      usedReceipts: used,
      priorChecks: prior,
      ledgerStartAt: start,
      now: _now,
      settings: s,
      selfCheckId: self,
    );

VerdictCode code(Verdict v) => v.code;

void main() {
  test('1 · same-network TID + amount, unclaimed → Payment received (verdict 1)', () {
    final v = run(receipt(), ledger: [pay(1, tid: 'T1')]);
    expect(v, const Verdict(code: VerdictCode.verifiedMatch, matchedPaymentId: 1));

    // An unknown network on either side does not block a TID match.
    expect(code(run(receipt(network: null), ledger: [pay(1, tid: 'T1')])), VerdictCode.verifiedMatch);
    expect(code(run(receipt(), ledger: [pay(1, tid: 'T1', network: PaymentNetwork.unknown)])),
        VerdictCode.verifiedMatch);

    // Two *known, different* networks are not a TID match: it falls to the
    // composite rule and can only reach verdict 2, never 1.
    final cross = run(receipt(), ledger: [pay(1, tid: 'T1', network: PaymentNetwork.easypaisa)]);
    expect(code(cross), VerdictCode.likelyMatch);
  });

  test('2 · TID found but amount differs or is unreadable → mismatch, never green', () {
    for (final r in [receipt(amount: 250000), receipt(amount: null)]) {
      final v = run(r, ledger: [pay(1, tid: 'T1')]);
      expect(v.code, VerdictCode.noPaymentFound);
      expect(v.reason, VerdictReason.tidAmountMismatch);
      expect(v.code.isGreen, isFalse);
    }
  });

  test('3 · TID already used → Screenshot already used, with the original time', () {
    final used = {'T1': const UsedReceipt(receiptTid: 'T1', checkId: 9, source: UsedReceiptSource.fulfilled, usedAt: 123)};
    final v = run(receipt(), ledger: [pay(1, tid: 'T1')], used: used);
    expect(v.code, VerdictCode.receiptAlreadyFulfilled);
    expect(v.reason, VerdictReason.tidUsed);
    expect(v.usedAt, 123);

    // The check that owns the used receipt is not blocked by it on a re-run.
    expect(code(run(receipt(), ledger: [pay(1, tid: 'T1')], used: used, self: 9)), VerdictCode.verifiedMatch);
  });

  test('4 · same image already fulfilled, TID unreadable → Screenshot already used', () {
    CheckSummary prior(int id, CheckStatus s) => CheckSummary(
        id: id, imageSha256: 'img', status: s, verdict: VerdictCode.verifiedMatch);
    final r = receipt(tid: null);

    final v = run(r, prior: [prior(5, CheckStatus.fulfilled)]);
    expect(v.code, VerdictCode.receiptAlreadyFulfilled);
    expect(v.reason, VerdictReason.imageReused);

    expect(code(run(r, prior: [prior(5, CheckStatus.claimed)])), VerdictCode.noPaymentFound);
    expect(code(run(r, prior: [prior(5, CheckStatus.fulfilled)], self: 5)), VerdictCode.noPaymentFound);
    expect(code(run(r, prior: [prior(5, CheckStatus.fulfilled)], sha: 'other')), VerdictCode.noPaymentFound);
  });

  test('5 · payment with this TID already fulfilled → Screenshot already used (before amount is judged)', () {
    final v = run(receipt(amount: 999), ledger: [pay(1, tid: 'T1', status: PaymentStatus.fulfilled)]);
    expect(v.code, VerdictCode.receiptAlreadyFulfilled);
    expect(v.reason, VerdictReason.paymentFulfilled);
    expect(v.matchedPaymentId, 1);
  });

  test('6 · payment claimed by another check → Two orders, one payment; by this check → fine', () {
    final claimed = pay(1, tid: 'T1', status: PaymentStatus.claimed, claimedBy: 7);
    expect(run(receipt(), ledger: [claimed]), const Verdict(code: VerdictCode.conflictAlreadyClaimed, matchedPaymentId: 1));
    expect(code(run(receipt(amount: 999), ledger: [claimed])), VerdictCode.conflictAlreadyClaimed);
    expect(code(run(receipt(), ledger: [claimed], self: 7)), VerdictCode.verifiedMatch);
  });

  test('7 · without a TID the result is never green; an unmatched TID falls through to composite', () {
    final ledger = [pay(1, tid: 'T1')];
    final noTid = run(receipt(tid: null), ledger: ledger);
    expect(noTid.code, VerdictCode.likelyMatch);
    expect(noTid.code.isGreen, isFalse);

    final unknownTid = run(receipt(tid: 'T9'), ledger: ledger);
    expect(unknownTid.code, VerdictCode.likelyMatch);
    expect(unknownTid.matchedPaymentId, 1);
  });

  test('8 · names: exact and case-insensitive only; one letter off, masked or missing is no composite', () {
    final ledger = [pay(1, name: 'ayesha khan')];
    expect(code(run(receipt(tid: null, name: '  AYESHA   Khan '), ledger: ledger)), VerdictCode.likelyMatch);
    expect(code(run(receipt(tid: null, name: 'Aisha Khan'), ledger: ledger)), VerdictCode.noPaymentFound);
    expect(code(run(receipt(tid: null, name: 'Ayesha Khann'), ledger: ledger)), VerdictCode.noPaymentFound);

    // Masked on the receipt: not composite, so it ends at step D (7 or 6).
    expect(code(run(receipt(tid: null, name: 'Ay**ha Khan'), ledger: ledger)), VerdictCode.noPaymentFound);
    expect(code(run(receipt(tid: null, name: 'Ay**ha Khan', time: _now - 20 * Span.day), ledger: ledger, start: _now - 2 * Span.day)),
        VerdictCode.predatesLedger);
    // Masked on the ledger side, or a missing name/amount.
    expect(code(run(receipt(tid: null), ledger: [pay(1, name: 'ay**ha khan')])), VerdictCode.noPaymentFound);
    expect(code(run(receipt(tid: null, name: null), ledger: ledger)), VerdictCode.noPaymentFound);
    expect(code(run(receipt(tid: null, amount: null), ledger: ledger)), VerdictCode.noPaymentFound);
  });

  test('9 · digits: both present and different excludes the payment; otherwise they are not required', () {
    Verdict withDigits(String? ledgerDigits, String? receiptDigits) =>
        run(receipt(tid: null, digits: receiptDigits), ledger: [pay(1, digits: ledgerDigits)]);

    expect(code(withDigits('03001234567', '4568')), VerdictCode.noPaymentFound);
    expect(code(withDigits('03001234567', '4567')), VerdictCode.likelyMatch);
    expect(code(withDigits(null, '4567')), VerdictCode.likelyMatch);
    expect(code(withDigits('03001234567', null)), VerdictCode.likelyMatch);
    expect(code(withDigits('03001234567', '99')), VerdictCode.likelyMatch, reason: 'under 4 digits is unavailable');
  });

  test('10 · time window is inclusive at both edges and exclusive one millisecond beyond', () {
    final t = _now - 3 * Span.hour;
    Verdict at(int receivedAt) =>
        run(receipt(tid: null, time: t), ledger: [pay(1, at: receivedAt)]);

    expect(code(at(t - _window)), VerdictCode.likelyMatch);
    expect(code(at(t + _window)), VerdictCode.likelyMatch);
    expect(code(at(t - _window - 1)), VerdictCode.noPaymentFound);
    expect(code(at(t + _window + 1)), VerdictCode.noPaymentFound);

    // No receipt time: the window is [now - window, now].
    Verdict noTime(int receivedAt) =>
        run(receipt(tid: null, time: null), ledger: [pay(1, at: receivedAt)]);
    expect(code(noTime(_now - _window)), VerdictCode.likelyMatch);
    expect(code(noTime(_now)), VerdictCode.likelyMatch);
    expect(code(noTime(_now - _window - 1)), VerdictCode.noPaymentFound);
    expect(code(noTime(_now + 1)), VerdictCode.noPaymentFound);
  });

  test('11 · value ceiling turns Bank transfer matched into hold-dispatch only above the limit', () {
    Verdict amountOf(int a) =>
        run(receipt(tid: null, amount: a), ledger: [pay(1, amount: a)]);

    expect(amountOf(500000), const Verdict(code: VerdictCode.likelyMatch, matchedPaymentId: 1));
    final over = amountOf(500001);
    expect(over.code, VerdictCode.likelyMatch);
    expect(over.holdDispatch, isTrue);
    // A different ceiling moves the line.
    final lax = run(receipt(tid: null, amount: 500001),
        ledger: [pay(1, amount: 500001)],
        s: const MatcherSettings(ceilingPaisa: 600000, windowMs: _window, lookbackMs: 7 * Span.day));
    expect(lax.holdDispatch, isFalse);
  });

  test('12 · two unclaimed fits → 2 payments look the same, in a stable order; claimed ones are not counted', () {
    final a = pay(2, at: _now - 11 * Span.minute);
    final b = pay(1, at: _now - 12 * Span.minute);
    final v = run(receipt(tid: null), ledger: [a, b]);
    expect(v, const Verdict(code: VerdictCode.multipleCandidates, candidatePaymentIds: [1, 2]));

    final mixed = run(receipt(tid: null),
        ledger: [pay(1), pay(2, status: PaymentStatus.claimed, claimedBy: 8)]);
    expect(mixed, const Verdict(code: VerdictCode.likelyMatch, matchedPaymentId: 1));
  });

  test('13 · composite with nothing unclaimed: claimed → conflict, fulfilled → already used, claimed wins', () {
    final claimed = pay(1, status: PaymentStatus.claimed, claimedBy: 8);
    final fulfilled = pay(2, status: PaymentStatus.fulfilled);

    expect(code(run(receipt(tid: null), ledger: [claimed])), VerdictCode.conflictAlreadyClaimed);
    final f = run(receipt(tid: null), ledger: [fulfilled]);
    expect(f.code, VerdictCode.receiptAlreadyFulfilled);
    expect(f.reason, VerdictReason.paymentFulfilled);
    expect(code(run(receipt(tid: null), ledger: [fulfilled, claimed])), VerdictCode.conflictAlreadyClaimed);
  });

  test('14 · nothing matched: before setup or past the lookback → Sent before setup; otherwise No payment found', () {
    Verdict atTime(Object? time, {int? start}) =>
        run(receipt(tid: null, time: time), start: start ?? _now - 30 * Span.day);

    // Before PaidCheck was set up (set up 2 days ago, receipt 3 days ago: inside lookback).
    expect(code(atTime(_now - 3 * Span.day, start: _now - 2 * Span.day)), VerdictCode.predatesLedger);
    // Older than the 7 day lookback.
    expect(code(atTime(_now - 8 * Span.day)), VerdictCode.predatesLedger);
    // Exactly on the boundaries is not "before".
    expect(code(atTime(_now - 2 * Span.day, start: _now - 2 * Span.day)), VerdictCode.noPaymentFound);
    expect(code(atTime(_now - 7 * Span.day)), VerdictCode.noPaymentFound);
    // No time on the screenshot, or recent: just not here yet.
    expect(code(atTime(null)), VerdictCode.noPaymentFound);
    expect(code(atTime(_now - Span.minute)), VerdictCode.noPaymentFound);
    // A matching payment beats "before setup".
    expect(code(run(receipt(tid: null, time: _now - 3 * Span.day),
        ledger: [pay(1, at: _now - 3 * Span.day)], start: _now - 2 * Span.day)), VerdictCode.likelyMatch);
  });

  test('15 · invariants hold for 3,000 random cases (fixed seed): deterministic, never green or blue wrongly', () {
    final rng = Random(2026);
    T pick<T>(List<T> xs) => xs[rng.nextInt(xs.length)];

    for (var i = 0; i < 3000; i++) {
      final ledger = [
        for (var id = 1; id <= rng.nextInt(5); id++)
          pay(
            id,
            tid: pick(['A', 'B', null]),
            amount: pick([100, 200]),
            name: pick(['ali', 'sara', 'a**', null]),
            digits: pick([null, '1234', '9999']),
            at: _now - rng.nextInt(40) * Span.minute,
            status: pick(PaymentStatus.values),
            claimedBy: pick([null, 1, 2]),
            network: pick([PaymentNetwork.jazzcash, PaymentNetwork.easypaisa, PaymentNetwork.unknown]),
          ),
      ];
      final r = receipt(
        tid: pick(['A', 'B', 'C', null]),
        amount: pick([100, 200, null]),
        name: pick(['ali', 'Sara', 'x**', null]),
        digits: pick([null, '1234', '9999']),
        time: pick([_now - 10 * Span.minute, _now - 20 * Span.day, null]),
        network: pick([PaymentNetwork.jazzcash, null]),
      );
      final self = pick<int?>([null, 1, 2]);
      final used = rng.nextBool()
          ? {'A': UsedReceipt(receiptTid: 'A', checkId: pick([1, 3]), source: UsedReceiptSource.fulfilled, usedAt: 5)}
          : <String, UsedReceipt>{};

      final v = run(r, ledger: ledger, used: used, self: self);

      // Deterministic, whatever the input order.
      expect(run(r, ledger: ledger.reversed.toList(), used: used, self: self), v);

      LedgerPayment? matched() => v.matchedPaymentId == null
          ? null
          : ledger.firstWhere((p) => p.id == v.matchedPaymentId);

      if (v.code == VerdictCode.verifiedMatch) {
        final p = matched()!;
        expect(r.tid, isNotNull, reason: 'green needs a TID');
        expect(p.transactionId, r.tid);
        expect(p.amountPaisa, r.amountPaisa);
        expect(used[r.tid]?.checkId == self || !used.containsKey(r.tid), isTrue, reason: 'green for a used TID');
      }
      if (v.code == VerdictCode.verifiedMatch || v.code == VerdictCode.likelyMatch) {
        final p = matched()!;
        expect(p.status == PaymentStatus.unclaimed || (p.status == PaymentStatus.claimed && p.claimedByCheckId == self), isTrue,
            reason: 'verdict 1/2 for a payment that is fulfilled or held by another check');
      }
      if (v.holdDispatch) expect(v.code, VerdictCode.likelyMatch);
      if (v.candidatePaymentIds.isNotEmpty) {
        expect(v.code, VerdictCode.multipleCandidates);
        expect(v.candidatePaymentIds.length, greaterThanOrEqualTo(2));
      }
      if (v.reason == VerdictReason.tidAmountMismatch) expect(v.code, VerdictCode.noPaymentFound);
    }
  });
}
