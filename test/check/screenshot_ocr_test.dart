import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/check/ocr_engine.dart';
import 'package:paidcheck/check/receipt_extractor.dart';
import 'package:paidcheck/check/receipt_rules.dart';
import 'package:paidcheck/check/receipt_time.dart';
import 'package:paidcheck/check/screenshot_reader.dart';
import 'package:paidcheck/core/models/models.dart';
import 'package:paidcheck/core/names.dart';

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

final _rules = ReceiptRules.fromJson(_json('assets/rules/receipt_rules.json'));

ReceiptExtractor extractor({int offset = 0}) => ReceiptExtractor(_rules, utcOffsetMinutes: offset);

class _FakeOcr implements OcrEngine {
  final List<String>? lines;
  _FakeOcr(this.lines);

  @override
  Future<List<OcrLine>> recogniseLines(Uint8List imageBytes) async {
    if (lines == null) throw StateError('engine crashed with text: Rs 98,765');
    return [for (final l in lines!) OcrLine(l)];
  }
}

void main() {
  test('1 · every receipt fixture extracts exactly what it expects (incl. balance, two TIDs, two amounts, compressed OCR)', () {
    final fixtures = (jsonDecode(
      File('test/fixtures/receipts/receipt_fixtures.json').readAsStringSync(),
    ) as List).cast<Map<String, dynamic>>();
    expect(fixtures.length, greaterThanOrEqualTo(5));

    for (final f in fixtures) {
      final id = f['id'];
      final e = f['expected'] as Map<String, dynamic>;
      final out = extractor(offset: 300).extractText(f['ocr_text'] as String);

      expect(
        out.fields.network,
        PaymentNetwork.fromString(e['network'] as String),
        reason: '$id network',
      );
      expect(out.fields.tid, e['tid'], reason: '$id tid');
      expect(out.fields.amountPaisa, e['amount_paisa'], reason: '$id amount');
      expect(out.fields.payerName, normaliseName(e['payer_name'] as String?), reason: '$id name');
      expect(out.fields.payerDigits, e['payer_digits'], reason: '$id digits');
      expect(out.fields.receiptTime != null, e['receipt_time_approx'], reason: '$id time');
      if (e.containsKey('ambiguous')) {
        expect(
          out.ambiguous.map((a) => a.name).toSet(),
          (e['ambiguous'] as List).toSet(),
          reason: '$id ambiguous',
        );
      }
    }
  });

  test('2 · never guesses: a balance is not an amount, conflicting values are dropped and flagged, junk reads as nothing', () {
    // Only a balance on the screen: no amount at all.
    final onlyBalance = extractor().extractText(
      'JazzCash\nBalance: Rs 98,765.00\nAvailable balance Rs 98,765',
    );
    expect(onlyBalance.fields.amountPaisa, isNull);
    expect(onlyBalance.fastPath, isFalse);

    // Two different names, two different TIDs: both dropped, flagged.
    final conflict = extractor().extractText(
      'Easypaisa\nAmount: Rs 100\nFrom: Ali\nSender: Sara\nTID: AAA111222\nTrx ID: BBB333444',
    );
    expect(conflict.fields.payerName, isNull);
    expect(conflict.fields.tid, isNull);
    expect(conflict.ambiguous, containsAll([ReceiptField.payerName, ReceiptField.tid]));
    expect(conflict.tidUnclear, isTrue);
    expect(conflict.fields.amountPaisa, 10000);

    // The same TID printed twice is one TID, not an ambiguity.
    expect(
      extractor().extractText('JazzCash\nTID: AAA111222\nTransaction ID: aaa-111-222').fields.tid,
      'AAA111222',
    );

    // Masked digits are kept exactly as shown; an unrelated "Account" line is not a value.
    expect(
      extractor().extractText('Easypaisa\nMobile: 0345****567').fields.payerDigits,
      '0345****567',
    );
    expect(
      extractor().extractText('JazzCash\nTo: My Account\nTID: AAA111222').fields.payerDigits,
      isNull,
    );

    // Nothing recognisable: everything null, nothing flagged.
    final junk = extractor().extractText('hello world\n12:30\n???');
    expect(junk.fields, const ReceiptFields());
    expect(junk.ambiguous, isEmpty);

    // Redacted printing.
    expect(onlyBalance.toString(), isNot(contains('98')));
  });

  test('3 · receipt time: rule formats, local offset to UTC, impossible dates skipped, two different times flagged', () {
    int utc(int y, int mo, int d, int h, int mi, [int s = 0]) =>
        DateTime.utc(y, mo, d, h, mi, s).millisecondsSinceEpoch;

    expect(parseReceiptTimes('Date: 20/10/2026 14:30', 'dd/MM/yyyy HH:mm', 0), [
      utc(2026, 10, 20, 14, 30),
    ]);
    expect(parseReceiptTimes('20 Oct 2026, 14:30', 'dd MMM yyyy, HH:mm', 300), [
      utc(2026, 10, 20, 9, 30),
    ], reason: 'PKT (+5) is five hours ahead of UTC');
    expect(parseReceiptTimes('18/10/2026 10:02:11', 'dd/MM/yyyy HH:mm:ss', 0), [
      utc(2026, 10, 18, 10, 2, 11),
    ]);
    expect(parseReceiptTimes('31/02/2026 14:30', 'dd/MM/yyyy HH:mm', 0), isEmpty);
    expect(parseReceiptTimes('20/10/2026 25:30', 'dd/MM/yyyy HH:mm', 0), isEmpty);
    expect(parseReceiptTimes('20 Foo 2026, 14:30', 'dd MMM yyyy, HH:mm', 0), isEmpty);
    expect(
      parseReceiptTimes('120/10/2026 14:30', 'dd/MM/yyyy HH:mm', 0),
      isEmpty,
      reason: 'digits must not be partial',
    );

    final two = extractor().extractText('JazzCash\n20/10/2026 14:30\n21/10/2026 09:00');
    expect(two.fields.receiptTime, isNull);
    expect(two.ambiguous, contains(ReceiptField.time));
    final same = extractor().extractText('JazzCash\n20/10/2026 14:30\nDate 20/10/2026 14:30');
    expect(same.fields.receiptTime, utc(2026, 10, 20, 14, 30));
  });

  test('4 · ScreenshotReader returns fields + SHA-256 only, and an OCR crash becomes "nothing read", never an exception', () async {
    final bytes = Uint8List.fromList(utf8.encode('abc'));
    const abc = 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad';

    final ok = await ScreenshotReader(
      ocr: _FakeOcr(['JazzCash', 'Amount: Rs 2,500', 'From: Ayesha Khan']),
      extractor: extractor(),
    ).read(bytes);
    expect(ok.imageSha256, abc);
    expect(ok.extraction.fields.amountPaisa, 250000);
    expect(ok.extraction.fastPath, isTrue);
    expect(ok.toString(), isNot(contains('2500')));

    final crashed = await ScreenshotReader(ocr: _FakeOcr(null), extractor: extractor()).read(bytes);
    expect(crashed.extraction.ocrFailed, isTrue);
    expect(crashed.extraction.fastPath, isFalse);
    expect(crashed.extraction.fields, const ReceiptFields());
    expect(crashed.imageSha256, abc, reason: 'the hash is still needed for reuse detection');
  });

  test('5 · fast path needs an unambiguous amount plus TID or name; network detection; shipped rules load', () {
    bool fast(String text) => extractor().extractText(text).fastPath;
    expect(fast('JazzCash\nAmount: Rs 100\nTID: AAA111222'), isTrue);
    expect(fast('JazzCash\nAmount: Rs 100\nFrom: Ali'), isTrue);
    expect(fast('JazzCash\nAmount: Rs 100'), isFalse);
    expect(fast('JazzCash\nFrom: Ali\nTID: AAA111222'), isFalse);
    expect(fast('JazzCash\nAmount: Rs 100\nAmount: Rs 200\nFrom: Ali'), isFalse);

    // Network: one keyword hit → that network; none → null; two → null and flagged.
    expect(
      extractor().extractText('Easypaisa\nAmount: Rs 1').fields.network,
      PaymentNetwork.easypaisa,
    );
    final none = extractor().extractText('Amount: Rs 1');
    expect(none.fields.network, isNull);
    expect(none.ambiguous, isNot(contains(ReceiptField.network)));
    final both = extractor().extractText('JazzCash to Easypaisa\nAmount: Rs 1');
    expect(both.fields.network, isNull);
    expect(both.ambiguous, contains(ReceiptField.network));
    // Without a network the generic labels still work.
    expect(none.fields.amountPaisa, 100);

    // The shipped rules parse, cover every allowlist network, and are still placeholders.
    expect(_rules.networks, hasLength(6));
    expect(_rules.networks.every((n) => !n.verified), isTrue);
    expect(_rules.forNetwork(PaymentNetwork.jazzcash)!.tidLabels, contains('Transaction ID'));
    expect(_rules.forNetwork(PaymentNetwork.unknown), isNull);
  });

  test('6 · common TID and sender labels are accepted on any network, same line or next line', () {
    for (final label in [
      'TID',
      'Trx ID',
      'Txn ID',
      'Transaction ID',
      'Ref',
      'Reference No',
      'Raast ID',
    ]) {
      expect(
        extractor().extractText('Rs 100\n$label: ABC123456789').fields.tid,
        'ABC123456789',
        reason: label,
      );
      expect(
        extractor().extractText('Rs 100\n$label\nabc123456789').fields.tid,
        'ABC123456789',
        reason: '$label (next line)',
      );
    }
    for (final label in ['Source Acc. Title', 'From', 'Sender', 'Sent by', 'Paid by']) {
      expect(
        extractor().extractText('Rs 100\n$label: Ahmed Khan').fields.payerName,
        normaliseName('Ahmed Khan'),
        reason: label,
      );
    }
    // Every network keeps the common labels after its own.
    expect(
      _rules.forNetwork(PaymentNetwork.jazzcash)!.tidLabels,
      containsAll(['Transaction ID', 'Raast ID']),
    );
  });

  test('7 · a name is never guessed from a bare line, the header or a receiver-side label; only sender-side labels give one', () {
    final out = extractor().extractText('Rs 1,500.00\nTID: ABC123456789\nAhmed Khan');
    expect(out.fields.amountPaisa, 150000);
    expect(out.fields.tid, 'ABC123456789');
    expect(out.fields.payerName, isNull);

    for (final text in [
      'Ahmed Khan\nRs 1,500.00\nSara Ali',
      'Rs 1,500.00\nDestination Acc. Title: Sara Ali',
      'Rs 1,500.00\nTo: Sara Ali',
      'Rs 1,500.00\nBeneficiary: Sara Ali',
      'Rs 1,500.00\nAccount Name: Sara Ali',
      'Rs 1,500.00\nName: Sara Ali',
    ]) {
      expect(extractor().extractText(text).fields.payerName, isNull, reason: text);
    }

    // A sender-side label wins, with the receiver-side one beside it ignored.
    final both = extractor().extractText(
      'Rs 1,500.00\nSource Acc. Title: Ahmed Khan\nDestination Acc. Title: Sara Ali',
    );
    expect(both.fields.payerName, normaliseName('Ahmed Khan'));
  });
  test('9 · a sender name stops at the first digit, currency word or TID label, and never takes a next line that shows an amount', () {
    String? nameOf(String text) => extractor().extractText(text).fields.payerName;
    final ahmed = normaliseName('Ahmed Khan');

    expect(nameOf('Payment received from Ahmed Khan Rs 1,500.00'), ahmed);
    expect(nameOf('Sent by Ahmed Khan Rs 1,500'), ahmed);
    expect(nameOf('Paid by: Ahmed Khan PKR 1500'), ahmed);
    expect(nameOf('From: Ahmed Khan (03001234567)'), ahmed);
    expect(nameOf('From: Ahmed Khan TID ABC123456789'), ahmed);
    expect(nameOf('From: Ahmed Khan ABC123456789'), ahmed);
    expect(nameOf('Rs 1,500.00\nSender: Ahmed Khan\nTID: ABC123456789'), ahmed);

    // A label whose next line is the amount gives no name from that line.
    expect(nameOf('From\nRs 1,500.00'), isNull);
    expect(nameOf('Sender\nPKR 1,500'), isNull);
    expect(nameOf('From\n1,500.00'), isNull);
    // ...and a value that is only an amount or an ID is empty, not a name.
    expect(nameOf('From: Rs 1,500.00'), isNull);
    expect(nameOf('From: ABC123456789'), isNull);
    // No amount or ID text ever ends up inside a name.
    for (final t in [
      'Received from Ahmed Khan Rs 1,500.00',
      'Paid by: Ahmed Khan 03001234567',
      'Sent by Ahmed Khan PKR 5',
    ]) {
      expect(nameOf(t), isNot(matches(RegExp(r'\d|\brs\b|\bpkr\b'))), reason: t);
    }
  });

  test('8 · raw OCR text is carried only when the reader is built with captureDebugText', () async {
    final bytes = Uint8List.fromList(utf8.encode('abc'));
    final ocr = _FakeOcr(['Rs 1,500.00', 'TID: ABC123456789']);

    final release = await ScreenshotReader(ocr: ocr, extractor: extractor()).read(bytes);
    expect(release.debugText, isNull);

    final debug = await ScreenshotReader(
      ocr: ocr,
      extractor: extractor(),
      captureDebugText: true,
    ).read(bytes);
    expect(debug.debugText, 'Rs 1,500.00\nTID: ABC123456789');
    expect(debug.toString(), isNot(contains('1,500')));
  });

  test('10 · the paying account keeps its name when the receipt has other From/Sender lines, wallet names, or "Sender Name"', () {
    const core =
        'Amount Sent: Rs. 10\nTransaction ID: 6AE260BFCA735A088285C408\nSource Acc. Title: Test Payer Name\n'
        'Destination Acc. Title: Test Receiver\nDate & Time: 29 Oct 2026 01:53 AM\nChannel: Raast';
    String? nameOf(String text) => extractor().extractText(text).fields.payerName;
    final want = normaliseName('Test Payer Name');

    expect(nameOf(core), want);
    // Before: each of these made two different candidates, so the name was dropped and the check could not match.
    expect(
      nameOf('Money sent from NayaPay to JazzCash\n$core'),
      want,
      reason: 'a wallet name is not a person',
    );
    expect(nameOf('From: NayaPay\n$core'), want);
    expect(
      nameOf('$core\nSender Name: Test Payer Name'),
      want,
      reason: '"Name:" after the label is not part of the name',
    );
    expect(
      nameOf('$core\nFrom: Test P.'),
      want,
      reason: 'the account-title name wins over a looser label',
    );
    expect(nameOf('$core\nSender: Someone Else'), want);
    // "Sender Name" / "Sender Account Title" on their own are read without the label words.
    expect(nameOf('Rs. 10\nSender Name: Test Payer Name'), want);
    expect(nameOf('Rs. 10\nSender Account Title: Test Payer Name'), want);

    // Without an account-title line, two different loose labels are still a conflict: nothing is guessed.
    expect(nameOf('Rs. 10\nFrom: Test Ali\nSender: Test Sara'), isNull);
    // Two different account-title names are a conflict too.
    expect(nameOf('Rs. 10\nSource Acc. Title: Test Ali\nSource Acc. Title: Test Sara'), isNull);
    // A name that is only a wallet name is nothing.
    expect(nameOf('Rs. 10\nFrom: NayaPay'), isNull);
  });
}
