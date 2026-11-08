import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/check/check_flow.dart';
import 'package:paidcheck/check/generic_extractor.dart';
import 'package:paidcheck/check/ocr_engine.dart';
import 'package:paidcheck/check/receipt_extractor.dart';
import 'package:paidcheck/check/receipt_rows.dart';
import 'package:paidcheck/check/receipt_rules.dart';
import 'package:paidcheck/check/screenshot_reader.dart';
import 'package:paidcheck/core/models/models.dart';
import 'package:paidcheck/core/names.dart';

import 'check_rig.dart';

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

/// What the app builds: receipt rules plus the generic extractor, Pakistan time.
final _extractor = ReceiptExtractor(
  ReceiptRules.fromJson(_json('assets/rules/receipt_rules.json')),
  generic: GenericExtractor(GenericRules.fromJson(_json('assets/rules/generic_rules.json'))),
);

class _BoxedOcr implements OcrEngine {
  final List<OcrLine> lines;
  _BoxedOcr(this.lines);
  @override
  Future<List<OcrLine>> recogniseLines(Uint8List imageBytes) async => lines;
}

/// A line of text at row [row] (30 px tall, 50 px apart), in the label column
/// or the value column.
OcrLine _cell(String text, int row, {required bool value}) => OcrLine(
  text,
  left: value ? 400 : 20,
  top: 100.0 + row * 50,
  right: value ? 700 : 300,
  bottom: 130.0 + row * 50,
);

/// A two-column receipt the way ML Kit lists it: the header, then every label,
/// then every value.
List<OcrLine> _twoColumnReceipt() {
  const rows = [
    ['Amount Sent', 'Rs. 5'],
    ['Transaction ID', '6ae23f87ca735a0882838838'],
    ['Source Acc. Title', 'Hamza Bilal Raza Qureshi'],
    ['Destination Acc. Title', 'Sara Receiver Malik'],
    ['Date & Time', '28 Oct 2026 11:31 PM'],
    ['Channel', 'Raast'],
  ];
  return [
    const OcrLine('Zainab Header Tester', left: 20, top: 20, right: 400, bottom: 50),
    const OcrLine('Transfer Successful', left: 20, top: 60, right: 400, bottom: 90),
    for (var i = 0; i < rows.length; i++) _cell(rows[i][0], i, value: false),
    for (var i = 0; i < rows.length; i++) _cell(rows[i][1], i, value: true),
  ];
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('1 · rows are rebuilt from boxes: labels pair with the value on their row, single columns and box-less text stay as they are', () {
    final rows = rebuildRows(_twoColumnReceipt());
    expect(
      rows,
      containsAll([
        'Amount Sent: Rs. 5',
        'Transaction ID: 6ae23f87ca735a0882838838',
        'Source Acc. Title: Hamza Bilal Raza Qureshi',
        'Date & Time: 28 Oct 2026 11:31 PM',
        'Channel: Raast',
      ]),
    );
    expect(
      rows.indexOf('Amount Sent: Rs. 5'),
      lessThan(rows.indexOf('Channel: Raast')),
      reason: 'top to bottom',
    );

    // One column: every row has one cell, so the text is untouched.
    final single = [
      const OcrLine('Transaction ID', left: 20, top: 100, right: 300, bottom: 130),
      const OcrLine('6ae23f87ca735a0882838838', left: 20, top: 150, right: 300, bottom: 180),
    ];
    expect(rebuildRows(single), ['Transaction ID', '6ae23f87ca735a0882838838']);

    // No boxes at all (or an engine that gives none): the lines as read.
    expect(rebuildRows(const [OcrLine('b'), OcrLine('a')]), ['b', 'a']);
    // Two values side by side are joined, not turned into a label and value.
    expect(rebuildRows([_cell('Rs. 5', 0, value: false), _cell('11:31 PM', 0, value: true)]), [
      'Rs. 5 11:31 PM',
    ]);
  });

  test('2 · a two-column receipt reads fully, and the payer is the source account, never the header or the destination', () async {
    final reading = await ScreenshotReader(
      ocr: _BoxedOcr(_twoColumnReceipt()),
      extractor: _extractor,
    ).read(Uint8List.fromList(utf8.encode('img')));
    final f = reading.extraction.fields;
    expect(f.amountPaisa, 500);
    expect(f.tid, '6AE23F87CA735A0882838838');
    expect(f.payerName, normaliseName('Hamza Bilal Raza Qureshi'));
    expect(f.network, isNull, reason: 'Raast is not one of the wallets');
    // 11:31 PM Pakistan time is 18:31 UTC.
    expect(f.receiptTime, DateTime.utc(2026, 10, 28, 18, 31).millisecondsSinceEpoch);

    // Header name and destination alone: no payer name at all.
    final noSource = _twoColumnReceipt()
      ..removeWhere((l) => l.text.contains('Hamza') || l.text == 'Source Acc. Title');
    final r2 = await ScreenshotReader(
      ocr: _BoxedOcr(noSource),
      extractor: _extractor,
    ).read(Uint8List.fromList(utf8.encode('img2')));
    expect(r2.extraction.fields.payerName, isNull);
  });

  test('3 · acceptance: that receipt and the verified Raast notification a minute later is a Likely Match', () async {
    final r = Rig();
    addTearDown(r.close);
    final receiptAt = DateTime.utc(2026, 10, 28, 18, 31).millisecondsSinceEpoch;
    r.clock.now = receiptAt + 9 * 60000;
    // The JazzCash Raast notification: Rs 5.0 from the sender, its own TID.
    await r.pay(
      5,
      tid: '728504988215',
      name: 'Hamza Bilal Raza Qureshi',
      receivedAt: receiptAt + 60000,
    );

    final reading = await ScreenshotReader(
      ocr: _BoxedOcr(_twoColumnReceipt()),
      extractor: _extractor,
    ).read(Uint8List.fromList(utf8.encode('img3')));
    final outcome = await r.flow.submit(
      CheckInput(fields: reading.extraction.fields, imageSha256: reading.imageSha256),
    );
    expect(outcome.check.verdict, VerdictCode.likelyMatch);
  });
}
