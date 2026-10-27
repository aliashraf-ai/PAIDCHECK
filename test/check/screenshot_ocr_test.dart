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
  Future<List<String>> recogniseLines(Uint8List imageBytes) async {
    if (lines == null) throw StateError('engine crashed with text: Rs 98,765');
    return lines!;
  }
}

void main() {
  test('1 · every receipt fixture extracts exactly what it expects (incl. balance, two TIDs, two amounts, compressed OCR)', () {
    final fixtures = (jsonDecode(File('test/fixtures/receipts/receipt_fixtures.json').readAsStringSync()) as List)
        .cast<Map<String, dynamic>>();
    expect(fixtures.length, greaterThanOrEqualTo(5));

    for (final f in fixtures) {
      final id = f['id'];
      final e = f['expected'] as Map<String, dynamic>;
      final out = extractor(offset: 300).extractText(f['ocr_text'] as String);

      expect(out.fields.network, PaymentNetwork.fromString(e['network'] as String), reason: '$id network');
      expect(out.fields.tid, e['tid'], reason: '$id tid');
      expect(out.fields.amountPaisa, e['amount_paisa'], reason: '$id amount');
      expect(out.fields.payerName, normaliseName(e['payer_name'] as String?), reason: '$id name');
      expect(out.fields.payerDigits, e['payer_digits'], reason: '$id digits');
      expect(out.fields.receiptTime != null, e['receipt_time_approx'], reason: '$id time');
      if (e.containsKey('ambiguous')) {
        expect(out.ambiguous.map((a) => a.name).toSet(), (e['ambiguous'] as List).toSet(), reason: '$id ambiguous');
      }
    }
  });

  test('2 · never guesses: a balance is not an amount, conflicting values are dropped and flagged, junk reads as nothing', () {
    // Only a balance on the screen: no amount at all.
    final onlyBalance = extractor().extractText('JazzCash\nBalance: Rs 98,765.00\nAvailable balance Rs 98,765');
    expect(onlyBalance.fields.amountPaisa, isNull);
    expect(onlyBalance.fastPath, isFalse);

    // Two different names, two different TIDs: both dropped, flagged.
    final conflict = extractor().extractText('Easypaisa\nAmount: Rs 100\nFrom: Ali\nSender: Sara\nTID: AAA111222\nTrx ID: BBB333444');
    expect(conflict.fields.payerName, isNull);
    expect(conflict.fields.tid, isNull);
    expect(conflict.ambiguous, containsAll([ReceiptField.payerName, ReceiptField.tid]));
    expect(conflict.tidUnclear, isTrue);
    expect(conflict.fields.amountPaisa, 10000);

    // The same TID printed twice is one TID, not an ambiguity.
    expect(extractor().extractText('JazzCash\nTID: AAA111222\nTransaction ID: aaa-111-222').fields.tid, 'AAA111222');

    // Masked digits are kept exactly as shown; an unrelated "Account" line is not a value.
    expect(extractor().extractText('Easypaisa\nMobile: 0345****567').fields.payerDigits, '0345****567');
    expect(extractor().extractText('JazzCash\nTo: My Account\nTID: AAA111222').fields.payerDigits, isNull);

    // Nothing recognisable: everything null, nothing flagged.
    final junk = extractor().extractText('hello world\n12:30\n???');
    expect(junk.fields, const ReceiptFields());
    expect(junk.ambiguous, isEmpty);

    // Redacted printing.
    expect(onlyBalance.toString(), isNot(contains('98')));
  });

  test('3 · receipt time: rule formats, local offset to UTC, impossible dates skipped, two different times flagged', () {
    int utc(int y, int mo, int d, int h, int mi, [int s = 0]) => DateTime.utc(y, mo, d, h, mi, s).millisecondsSinceEpoch;

    expect(parseReceiptTimes('Date: 20/10/2026 14:30', 'dd/MM/yyyy HH:mm', 0), [utc(2026, 10, 20, 14, 30)]);
    expect(parseReceiptTimes('20 Oct 2026, 14:30', 'dd MMM yyyy, HH:mm', 300), [utc(2026, 10, 20, 9, 30)],
        reason: 'PKT (+5) is five hours ahead of UTC');
    expect(parseReceiptTimes('18/10/2026 10:02:11', 'dd/MM/yyyy HH:mm:ss', 0), [utc(2026, 10, 18, 10, 2, 11)]);
    expect(parseReceiptTimes('31/02/2026 14:30', 'dd/MM/yyyy HH:mm', 0), isEmpty);
    expect(parseReceiptTimes('20/10/2026 25:30', 'dd/MM/yyyy HH:mm', 0), isEmpty);
    expect(parseReceiptTimes('20 Foo 2026, 14:30', 'dd MMM yyyy, HH:mm', 0), isEmpty);
    expect(parseReceiptTimes('120/10/2026 14:30', 'dd/MM/yyyy HH:mm', 0), isEmpty, reason: 'digits must not be partial');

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
    expect(extractor().extractText('Easypaisa\nAmount: Rs 1').fields.network, PaymentNetwork.easypaisa);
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
}
