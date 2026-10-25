import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/core/models/models.dart';
import 'package:paidcheck/core/time.dart';

void main() {
  group('enums', () {
    test('VerdictCode has the 7 PRD verdicts, numbered 1-7, in PRD order', () {
      expect(VerdictCode.values.map((v) => v.number), [1, 2, 3, 4, 5, 6, 7]);
      expect(VerdictCode.verifiedMatch.code, 'VERIFIED_MATCH');
      expect(VerdictCode.noPaymentFound.code, 'NO_PAYMENT_FOUND');
    });

    test('VerdictCode codes round-trip', () {
      for (final v in VerdictCode.values) {
        expect(VerdictCode.fromString(v.toDbCode()), v);
      }
    });

    test('unknown verdict code falls back to the conservative verdict, never green', () {
      final v = VerdictCode.fromString('SOMETHING_NEW');
      expect(v, VerdictCode.noPaymentFound);
      expect(v.isGreen, isFalse);
    });

    test('only verdict 1 is green', () {
      expect(VerdictCode.values.where((v) => v.isGreen), [VerdictCode.verifiedMatch]);
    });

    test('PaymentNetwork ids round-trip; unknown ids become unknown, not an error', () {
      for (final n in PaymentNetwork.values) {
        expect(PaymentNetwork.fromString(n.toDbString()), n);
      }
      expect(PaymentNetwork.fromString('JAZZCASH'), PaymentNetwork.jazzcash);
      expect(PaymentNetwork.fromString('bank_ubl'), PaymentNetwork.unknown);
      expect(PaymentNetwork.unknown.isKnown, isFalse);
      expect(PaymentNetwork.jazzcash.isKnown, isTrue);
    });

    test('status parsers default to the least-privileged state', () {
      expect(PaymentStatus.fromString('???'), PaymentStatus.unclaimed);
      expect(CheckStatus.fromString('???'), CheckStatus.open);
      expect(UsedReceiptSource.fromString('???'), UsedReceiptSource.fulfilled);
      expect(ConflictResolution.fromString('???'), isNull);
      expect(ConflictResolution.fromString(null), isNull);
    });

    test('ConflictResolution round-trips', () {
      for (final r in ConflictResolution.values) {
        expect(ConflictResolution.fromString(r.toDbString()), r);
      }
    });

    test('VerdictReason round-trips and tolerates null/unknown', () {
      for (final r in VerdictReason.values) {
        expect(VerdictReason.fromString(r.code), r);
      }
      expect(VerdictReason.fromString(null), isNull);
      expect(VerdictReason.fromString('NOPE'), isNull);
    });
  });

  group('entities', () {
    test('ReceiptFields equality and copyWith (closure can set null)', () {
      const a = ReceiptFields(tid: 'ABC', amountPaisa: 100);
      expect(a, const ReceiptFields(tid: 'ABC', amountPaisa: 100));
      expect(a.copyWith(tid: () => null).tid, isNull);
      expect(a.copyWith(amountPaisa: () => 200).amountPaisa, 200);
      expect(a.copyWith().tid, 'ABC');
    });

    test('toString never prints payment data', () {
      const r = ReceiptFields(tid: 'SECRET1', amountPaisa: 987654, payerName: 'ali');
      expect(r.toString(), isNot(contains('SECRET1')));
      expect(r.toString(), isNot(contains('987654')));
      expect(r.toString(), isNot(contains('ali')));

      const p = LedgerPayment(
        id: 1,
        sourcePackage: 'x',
        network: PaymentNetwork.jazzcash,
        amountPaisa: 987654,
        transactionId: 'SECRET1',
        senderName: 'ali',
        receivedAt: 1,
      );
      expect(p.toString(), isNot(contains('SECRET1')));
      expect(p.toString(), isNot(contains('987654')));
    });

    test('LedgerPayment defaults to unclaimed and copyWith changes only what it is told', () {
      const p = LedgerPayment(
        id: 1,
        sourcePackage: 'x',
        network: PaymentNetwork.easypaisa,
        amountPaisa: 5,
        receivedAt: 10,
      );
      expect(p.status, PaymentStatus.unclaimed);
      final claimed = p.copyWith(
        status: PaymentStatus.claimed,
        claimedByCheckId: () => 7,
      );
      expect(claimed.status, PaymentStatus.claimed);
      expect(claimed.claimedByCheckId, 7);
      expect(claimed.amountPaisa, 5);
      expect(claimed.copyWith(claimedByCheckId: () => null).claimedByCheckId, isNull);
      expect(p, isNot(claimed));
    });

    test('Verdict equality covers every field', () {
      const a = Verdict(code: VerdictCode.multipleCandidates, candidatePaymentIds: [1, 2]);
      expect(a, const Verdict(code: VerdictCode.multipleCandidates, candidatePaymentIds: [1, 2]));
      expect(a, isNot(const Verdict(code: VerdictCode.multipleCandidates, candidatePaymentIds: [2, 1])));
      expect(a, isNot(const Verdict(code: VerdictCode.likelyMatch, candidatePaymentIds: [1, 2])));
      expect(a.number, 3);
    });

    test('ScreenshotCheck carries PRD 6.2 parent_check_id and counted', () {
      const c = ScreenshotCheck(
        id: 2,
        createdAt: 1,
        parentCheckId: 1,
        counted: true,
        imageSha256: 'h',
        verdict: VerdictCode.noPaymentFound,
        lastEvaluatedAt: 1,
      );
      expect(c.parentCheckId, 1);
      expect(c.counted, isTrue);
      final s = c.toSummary();
      expect(s.imageSha256, 'h');
      expect(s.status, CheckStatus.open);
    });

    test('MatcherSettings defaults match PRD 11 and units convert', () {
      final d = MatcherSettings.defaults();
      expect(d.ceilingPaisa, 500000);
      expect(d.windowMs, 15 * 60 * 1000);
      expect(d.lookbackMs, 7 * 24 * 60 * 60 * 1000);
      final u = MatcherSettings.fromUnits(ceilingPaisa: 1, windowMinutes: 10, lookbackDays: 3);
      expect(u.windowMs, 600000);
      expect(u.lookbackMs, 3 * Span.day);
    });
  });

  group('clock', () {
    test('FixedClock returns what it is told and is a Clock', () {
      final Clock c = FixedClock(42);
      expect(c.nowMillis(), 42);
      (c as FixedClock).now = 43;
      expect(c.nowMillis(), 43);
    });

    test('SystemClock is UTC epoch millis, roughly now', () {
      final before = DateTime.now().toUtc().millisecondsSinceEpoch;
      final t = const SystemClock().nowMillis();
      final after = DateTime.now().toUtc().millisecondsSinceEpoch;
      expect(t, inInclusiveRange(before, after));
    });

    test('Span constants are consistent', () {
      expect(Span.hour, 60 * Span.minute);
      expect(Span.week, 7 * Span.day);
    });
  });
}
