import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/core/models/models.dart';

PaymentDraft? _draft({
  String amount = '1,500',
  String? tid = 'abc-123',
  String? name = '  Ayesha   Khan ',
  String? digits = '0300-123-4567',
  String network = 'jazzcash',
  int receivedAt = 1000,
  int now = 2000,
}) =>
    PaymentDraft.fromNotification(
      sourcePackage: 'com.x',
      network: network,
      amountRaw: amount,
      transactionId: tid,
      senderName: name,
      senderDigits: digits,
      receivedAt: receivedAt,
      now: now,
    );

void main() {
  group('PaymentDraft', () {
    test('normalises TID, name and digits (PRD §6.7) and converts the amount to paisa', () {
      final d = _draft()!;
      expect(d.amountPaisa, 150000);
      expect(d.transactionId, 'ABC123');
      expect(d.senderName, 'ayesha khan');
      expect(d.senderDigits, '03001234567');
      expect(d.network, PaymentNetwork.jazzcash);
      expect(d.receivedAt, 1000);
      expect(d.ingestedAt, 2000);
    });

    test('dedupe key is package|tid when a TID is present', () {
      expect(_draft()!.dedupeKey, 'com.x|ABC123');
      // Same TID, different spelling and amount: still the same payment.
      expect(_draft(tid: 'ABC 123', amount: '9')!.dedupeKey, 'com.x|ABC123');
    });

    test('without a TID the key is package|amount|name|postTime (PRD §6.1)', () {
      final d = _draft(tid: null)!;
      expect(d.dedupeKey, 'com.x|150000|ayesha khan|1000');
      expect(_draft(tid: '---')!.dedupeKey, 'com.x|150000|ayesha khan|1000');
      expect(_draft(tid: null, name: null)!.dedupeKey, 'com.x|150000||1000');
    });

    test('two payments with no TID differ by post time', () {
      expect(_draft(tid: null, receivedAt: 1)!.dedupeKey,
          isNot(_draft(tid: null, receivedAt: 2)!.dedupeKey));
    });

    test('a missing, malformed or non-positive amount yields no payment', () {
      for (final bad in ['', 'abc', '0', 'Rs 0.00', '15,00', '1500.123', '1 2']) {
        expect(_draft(amount: bad), isNull, reason: bad);
      }
    });

    test('unknown network ids become unknown instead of failing', () {
      expect(_draft(network: 'bank_ubl')!.network, PaymentNetwork.unknown);
    });

    test('digits under four are dropped', () {
      expect(_draft(digits: '123')!.senderDigits, isNull);
    });

    test('toString does not reveal the payment', () {
      final s = _draft()!.toString();
      expect(s, isNot(contains('ABC123')));
      expect(s, isNot(contains('150000')));
      expect(s, isNot(contains('ayesha')));
    });
  });

  group('AppSettings.sanitised (PRD §11 ranges)', () {
    test('defaults are already valid', () {
      final d = AppSettings.defaults;
      expect(d.sanitised().ceilingPaisa, d.ceilingPaisa);
      expect(d.sanitised().matchWindowMinutes, 15);
    });

    test('out-of-range values fall back to the defaults, never to something laxer', () {
      final s = AppSettings.defaults
          .copyWith(
            ceilingPaisa: -1,
            matchWindowMinutes: 9999,
            lookbackDays: 365,
            language: 'fr',
            shopName: '   ',
          )
          .sanitised();
      expect(s.ceilingPaisa, 500000);
      expect(s.matchWindowMinutes, 15);
      expect(s.lookbackDays, 7);
      expect(s.language, 'en');
      expect(s.shopName, 'My shop');
    });

    test('each documented choice is accepted', () {
      for (final w in AppSettings.matchWindowChoices) {
        expect(AppSettings.defaults.copyWith(matchWindowMinutes: w).sanitised().matchWindowMinutes, w);
      }
      for (final l in AppSettings.lookbackChoices) {
        expect(AppSettings.defaults.copyWith(lookbackDays: l).sanitised().lookbackDays, l);
      }
      expect(AppSettings.defaults.copyWith(ceilingPaisa: 0).sanitised().ceilingPaisa, 0);
      expect(AppSettings.defaults.copyWith(ceilingPaisa: AppSettings.maxCeilingPaisa).sanitised().ceilingPaisa,
          AppSettings.maxCeilingPaisa);
      expect(AppSettings.defaults.copyWith(ceilingPaisa: AppSettings.maxCeilingPaisa + 1).sanitised().ceilingPaisa, 500000);
    });

    test('converts to matcher settings', () {
      final m = AppSettings.defaults.copyWith(matchWindowMinutes: 30, lookbackDays: 14).toMatcherSettings();
      expect(m.windowMs, 30 * 60 * 1000);
      expect(m.lookbackMs, 14 * 24 * 60 * 60 * 1000);
    });
  });
}
