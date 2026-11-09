import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/check/generic_extractor.dart';
import 'package:paidcheck/check/receipt_extractor.dart';
import 'package:paidcheck/check/receipt_rules.dart';
import 'package:paidcheck/check/receipt_time.dart';

Map<String, dynamic> _json(String path) => jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

final _generic = GenericExtractor(GenericRules.fromJson(_json('assets/rules/generic_rules.json')));
final _receiptRules = ReceiptRules.fromJson(_json('assets/rules/receipt_rules.json'));

int _utc(int y, int mo, int d, int h, int mi) => DateTime.utc(y, mo, d, h, mi).millisecondsSinceEpoch;

void main() {
  test('generic extractor: the real JazzCash Raast and NayaPay shapes, five invented formats, and the rejections', () {
    final fixtures = (jsonDecode(File('test/fixtures/generic/generic_fixtures.json').readAsStringSync()) as List)
        .cast<Map<String, dynamic>>();
    var credits = 0, rejects = 0;

    for (final f in fixtures) {
      final id = f['id'];
      final text = [f['title'], f['text']].whereType<String>().join(' ');
      final e = f['expected'] as Map<String, dynamic>;
      final g = _generic.credit(text);

      if (e['credit'] == true) {
        credits++;
        expect(g, isNotNull, reason: '$id should read as an incoming payment');
        expect(g!.amountRaw, e['amount'], reason: '$id amount');
        if (e.containsKey('name')) expect(g.senderName, e['name'], reason: '$id name');
        if (e.containsKey('tid')) expect(g.transactionId, e['tid'], reason: '$id tid');
        if (e.containsKey('digits')) expect(g.senderDigits, e['digits'], reason: '$id digits');
        if (e.containsKey('network')) expect(g.network, e['network'], reason: '$id network');
        final fields = {'name': g.senderName, 'tid': g.transactionId, 'digits': g.senderDigits};
        for (final key in (e['absent'] as List? ?? const [])) {
          expect(fields[key], isNull, reason: '$id: $key must be absent');
        }
        // The owner's own account (03001112233, or a masked one after "in your") is never taken.
        expect(
          [
            g.senderDigits,
            g.senderName,
            g.transactionId,
          ].whereType<String>().any((v) => v.contains('001112233') || v == '9999'),
          isFalse,
          reason: id,
        );
      } else {
        rejects++;
        expect(g, isNull, reason: '$id must not be recorded');
        expect(_generic.isIncoming(text), e['incoming'], reason: '$id direction');
      }
    }
    expect(credits, greaterThanOrEqualTo(7));
    expect(rejects, greaterThanOrEqualTo(8));

    // Spot checks of the rules themselves.
    expect(_generic.fields('Rs 5 and Rs. 5.0 and PKR 5.00').amountRaw, '5', reason: '5, 5.0 and 5.00 are one amount');
    expect(_generic.fields('Rs 5 and Rs 6').amountRaw, isNull);
    expect(_generic.fields('TID: ABCDEFGH').transactionId, isNull, reason: 'an ID has a digit');
    expect(_generic.fields('TID: 12345').transactionId, isNull, reason: 'at least 6 characters');
    expect(_generic.fields('Trx. ID 998877').transactionId, '998877');
    expect(_generic.fields('invoice 123456789 Rs 5').transactionId, isNull, reason: 'only after a label');
    expect(_generic.fields('from Test Name in your account').senderName, 'Test Name');
    expect(_generic.fields('from Test Name Rs 5').senderName, 'Test Name');
    expect(_generic.fields('from test name').senderName, isNull, reason: 'capitalised words only');
    expect(_generic.fields('Received from Ali123 Khan').senderName, isNull, reason: 'a digit ends it before it starts');
  });

  test(
    'receipts: the generic fallback fills what the specific logic left, never overrides it, never reads a balance',
    () {
      final plain = ReceiptExtractor(_receiptRules, utcOffsetMinutes: 0);
      final withGeneric = ReceiptExtractor(_receiptRules, utcOffsetMinutes: 0, generic: _generic);

      // A receipt the label logic cannot fully read: a "Source Acc. Title", a 12-hour time, Raast named.
      const lines = [
        'JazzCash',
        'Payment successful via Raast',
        'Rs. 1,500.00 sent to Test Seller',
        '28 Oct 2026, 11:31 PM',
        'Source Acc. Title: Test Payer Name',
        'Raast ID: 800000000009',
      ];
      final before = plain.extractText(lines.join('\n')).fields;
      expect(before.receiptTime, isNull);
      expect(before.payerName, 'test payer name', reason: '"Source Acc. Title" is a sender-side label');
      expect(before.amountPaisa, 150000, reason: 'what the specific logic read is kept');

      final after = withGeneric.extractText(lines.join('\n')).fields;
      expect(after.payerName, 'test payer name');
      expect(after.receiptTime, _utc(2026, 10, 28, 23, 31));
      expect(after.tid, '800000000009');
      expect(
        after.amountPaisa,
        150000,
        reason: 'the buyer\'s own "sent to" is normal on a receipt: no direction rule here',
      );
      expect(before.network, isNotNull);
      expect(after.network, isNull, reason: 'Raast is named: not one of the wallets, so unknown');

      // The rupee sign is an amount marker for the generic extractor only.
      expect(plain.extractText('Easypaisa\nPaid ₨ 2,000 to Test Seller').fields.amountPaisa, isNull);
      expect(withGeneric.extractText('Easypaisa\nPaid ₨ 2,000 to Test Seller').fields.amountPaisa, 200000);

      // A field the specific logic found ambiguous stays empty and flagged.
      final two = withGeneric.extractText('Easypaisa\nAmount: Rs 100\nTID: AAA111222\nTrx ID: BBB333444');
      expect(two.fields.tid, isNull);
      expect(two.tidUnclear, isTrue);
      expect(two.fields.amountPaisa, 10000);

      // A balance is never an amount, with or without the generic extractor.
      final balance = withGeneric.extractText('JazzCash\nAvailable balance Rs 98,765\nBalance: PKR 98,765');
      expect(balance.fields.amountPaisa, isNull);
      expect(withGeneric.extractText('hello world\n12:30\n???').fields.tid, isNull);

      // Common time formats: 12-hour with AM/PM, day-first slashes, one-digit days; impossible ones are skipped.
      int? time(String line) => withGeneric.extractText('JazzCash\n$line').fields.receiptTime;
      expect(time('05 Nov 2026 12:05 AM'), _utc(2026, 11, 5, 0, 5), reason: '12 AM is 00:05');
      expect(time('5 Nov 2026, 12:05 PM'), _utc(2026, 11, 5, 12, 5), reason: '12 PM is 12:05');
      expect(time('28/10/2026 23:31'), _utc(2026, 10, 28, 23, 31));
      expect(time('28/10/2026 11:31 PM'), _utc(2026, 10, 28, 23, 31));
      expect(time('31 Feb 2026, 10:00 AM'), isNull);
      expect(time('28 Oct 2026, 13:00 PM'), isNull, reason: 'hour 13 on a 12-hour clock');
      expect(
        parseReceiptTimes('28 Oct 2026,   11:31 pm', 'dd MMM yyyy, hh:mm AMPM', 300).single,
        _utc(2026, 10, 28, 18, 31),
        reason: 'extra spaces and lower case are fine; PKT is five hours ahead of UTC',
      );
    },
  );

  test('phrase-based direction: name and amount in either order, outgoing and balance statements ignored, a mention of "balance" is not one', () {
    GenericFields? credit(String s) => _generic.credit(s);
    void incoming(String text, {required String amount, required String name}) {
      final g = credit(text);
      expect(g, isNotNull, reason: text);
      expect((g!.amountRaw, g.senderName), (amount, name), reason: text);
    }

    // Both NayaPay templates (title first, as the app joins them) and the JazzCash Raast sample.
    incoming(
      'Cha-Ching! 🤑 Rs. 3 received from Test Payer Name. Just the kind of notification we like.',
      amount: '3',
      name: 'Test Payer Name',
    );
    incoming(
      'Cha-Ching! 🤑 Test Payer Name sent you Rs. 2. Go ahead, check that balance.',
      amount: '2',
      name: 'Test Payer Name',
    );
    incoming(
      'Raast Incoming Payment Rs 5.0 received from Test Payer Name AC ***************123456789 in your JazzCash Mobile Account:03001112233 via Raast. TID: 900000000001',
      amount: '5.0',
      name: 'Test Payer Name',
    );

    // The same meaning in other word orders.
    incoming('You got Rs 750 from Test Payer Name', amount: '750', name: 'Test Payer Name');
    incoming("You've got Rs. 40 from Test Payer Name.", amount: '40', name: 'Test Payer Name');
    incoming(
      'Rs 900 has been credited to your account from Test Payer Name. Ref: 12345678',
      amount: '900',
      name: 'Test Payer Name',
    );
    incoming('Test Payer Name has sent you Rs 15', amount: '15', name: 'Test Payer Name');
    incoming('Test Payer Name paid you Rs 15.50', amount: '15.50', name: 'Test Payer Name');
    incoming('PKR 1,200 Test Payer Name sent you', amount: '1,200', name: 'Test Payer Name');
    // A title with punctuation before the name does not become part of it; a label word inside a name stays in it.
    incoming('Cha-Ching! Test Payer Name sent you Rs 2', amount: '2', name: 'Test Payer Name');
    incoming('Cha-Ching! Test Sender Name sent you Rs 2', amount: '2', name: 'Test Sender Name');
    incoming('Hi.\nTest Payer Name sent you Rs 2', amount: '2', name: 'Test Payer Name');
    expect(credit('sent you Rs 5'), isNull, reason: 'no name before the phrase, and nothing else to name them');
    expect(credit('test payer name sent you Rs 5'), isNull, reason: 'capitalised words only');
    expect(credit('Rs 5 from Test Payer Name sent you Rs 6'), isNull, reason: 'two amounts are never guessed');

    // Outgoing, OTP, bills: ignored.
    for (final s in [
      'You sent Rs 5 to Test Payer Name',
      'You have sent Rs 5 to Test Payer Name',
      'Rs 5 paid to Test Shop',
      'You have paid Rs 5 to Test Shop. Ref: 12345678',
      'Rs 200 debited from your account. Ref: 12345678',
      'Rs 3 transferred to Test Payer Name',
      'RAAST Payment Rs. 3.0 successfully sent to Test Payer Name',
      'Your OTP is 123456 for Rs 500 you received from Test Payer Name',
      'Your bill of Rs 1,200 has been received. Ref: 12345678',
    ]) {
      expect(_generic.isIncoming(s), isFalse, reason: s);
      expect(credit(s), isNull, reason: s);
    }

    // Balance statements are ignored; a message that only mentions "balance" is read.
    for (final s in [
      'Rs 5 received from Test Payer Name. Your balance is Rs 9,000.',
      'Test Payer Name sent you Rs 10. Available balance: Rs 9,000',
      'Rs 5 received from Test Payer Name. Current balance Rs 9,000',
    ]) {
      expect(credit(s), isNull, reason: s);
    }
    incoming('Test Payer Name sent you Rs 10. Check your balance in the app.', amount: '10', name: 'Test Payer Name');
    incoming(
      'Rs 10 received from Test Payer Name. Go ahead, check that balance.',
      amount: '10',
      name: 'Test Payer Name',
    );
  });
}
