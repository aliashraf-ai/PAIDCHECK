import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/check/generic_extractor.dart';
import 'package:paidcheck/check/notification_look.dart';
import 'package:paidcheck/check/ocr_engine.dart';
import 'package:paidcheck/check/receipt_extractor.dart';
import 'package:paidcheck/check/receipt_rules.dart';
import 'package:paidcheck/check/screenshot_reader.dart';
import 'package:paidcheck/core/db/database.dart';
import 'package:paidcheck/core/models/models.dart';
import 'package:paidcheck/core/names.dart';
import 'package:paidcheck/ledger/ledger_repository.dart';
import 'package:paidcheck/ui/check/check_flow_support.dart';

Map<String, dynamic> _json(String path) => jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

class _Ocr implements OcrEngine {
  final List<String> lines;
  _Ocr(this.lines);
  @override
  Future<List<OcrLine>> recogniseLines(Uint8List imageBytes) async => [for (final l in lines) OcrLine(l)];
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('1 · a notification with no TID, re-posted within 2 minutes, is one payment', () async {
    final db = PaidCheckDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final ledger = DriftLedgerRepository(db);
    const t = 1000000000;
    Future<bool> add({
      String pkg = 'com.nayapay.app',
      String amount = '5',
      String? name = 'Test Payer Name',
      String? tid,
      required int at,
    }) async => ledger.insertIfNew(
      PaymentDraft.fromNotification(
        sourcePackage: pkg,
        network: 'nayapay',
        amountRaw: amount,
        senderName: name,
        transactionId: tid,
        receivedAt: at,
        now: t,
      )!,
    );

    expect(await add(at: t), isTrue);
    expect(await add(at: t), isFalse, reason: 'same post time');
    expect(await add(at: t + 30000), isFalse, reason: 're-posted 30 s later');
    expect(await add(at: t + repostWindowMs), isFalse, reason: 'exactly 2 minutes is still one payment');
    expect(await add(at: t + repostWindowMs + 1), isTrue, reason: 'more than 2 minutes later is a new payment');

    // Anything different is a different payment.
    expect(await add(at: t + 10000, amount: '6'), isTrue);
    expect(await add(at: t + 10000, name: 'Other Test Name'), isTrue);
    expect(await add(at: t + 10000, pkg: 'com.sadapay.app'), isTrue);
    // Without a name nothing is merged, and a TID keeps its own key (package + TID, whatever the time).
    expect(await add(at: t + 10000, name: null), isTrue);
    expect(await add(at: t + 20000, name: null), isTrue);
    expect(await add(at: t, tid: 'TID123456'), isTrue);
    expect(await add(at: t + 5 * 60000, tid: 'TID123456'), isFalse);
    expect(await add(at: t + 5 * 60000, tid: 'TID654321'), isTrue);
    expect((await ledger.all()).length, 9);
  });

  test('2 · a labelled receipt name stops at a full stop, but keeps initials and titles', () {
    final extractor = ReceiptExtractor(
      ReceiptRules.fromJson(_json('assets/rules/receipt_rules.json')),
      generic: GenericExtractor(GenericRules.fromJson(_json('assets/rules/generic_rules.json'))),
    );
    String? nameOf(String text) => extractor.extractText('Rs. 5\n$text').fields.payerName;

    expect(
      nameOf('Source Acc. Title: Test Payer Name. Just the kind of notification we like.'),
      normaliseName('Test Payer Name'),
    );
    expect(nameOf('From: Test Payer Name. Thank you'), normaliseName('Test Payer Name'));
    expect(nameOf('From: Test Payer Name.'), normaliseName('Test Payer Name'));
    expect(nameOf('Sender: M. Ali Khan Test'), normaliseName('M. Ali Khan Test'));
    expect(nameOf('Sender: Mr. Ali Khan Test. Paid'), normaliseName('Mr. Ali Khan Test'));
    expect(nameOf('From: Test Payer Name'), normaliseName('Test Payer Name'));
  });

  test('3 · a screenshot that reads like a wallet notification is not checked; a receipt still is', () async {
    final rules = _json('assets/rules/notification_rules.json');
    final look = NotificationLook.fromJson(rules);
    final extractor = ReceiptExtractor(
      ReceiptRules.fromJson(_json('assets/rules/receipt_rules.json')),
      generic: GenericExtractor(GenericRules.fromJson(_json('assets/rules/generic_rules.json'))),
    );
    Future<bool> flagged(List<String> lines) async => (await ScreenshotReader(
      ocr: _Ocr(lines),
      extractor: extractor,
      notificationLook: look,
    ).read(Uint8List.fromList(utf8.encode('x')))).looksLikeNotification;

    // JazzCash Raast credit, the verified reject format, and the NayaPay credit (invented names and numbers).
    expect(
      await flagged([
        '9:41',
        'Raast Incoming Payment',
        'Rs 5.0 received from Test Payer Name AC ***************123456789 in your JazzCash Mobile Account:03001112233 via Raast. TID: 900000000001',
      ]),
      isTrue,
    );
    expect(
      await flagged([
        'RAAST Payment Rs. 3.0 successfully sent to Test Receiver AC ***************123456789 via Raast. TID: 900000000002',
      ]),
      isTrue,
    );
    expect(
      await flagged(['Cha-Ching!', 'Rs. 3 received from Test Payer Name. Just the kind of notification we like.']),
      isTrue,
    );
    // The text wraps across OCR lines.
    expect(
      await flagged([
        'Rs 5.0 received from Test Payer Name AC',
        '***************123456789 in your JazzCash Mobile Account:03001112233',
        'via Raast. TID: 900000000001',
      ]),
      isTrue,
    );

    // Receipts, a balance message and an OTP are not notifications of a payment.
    expect(await flagged(['JazzCash', 'Amount: Rs 2,500', 'From: Test Payer Name', 'TID: ABC123456789']), isFalse);
    expect(await flagged(['Amount Sent: Rs. 5', 'Source Acc. Title: Test Payer Name', 'Channel: Raast']), isFalse);
    expect(
      await flagged([
        'Rs 5.0 received from Test Payer Name AC ***************123456789 via Raast. TID: 900000000001 balance is Rs 9,000',
      ]),
      isFalse,
    );
    expect(await flagged([]), isFalse);

    // Without the rules the reader behaves as before.
    final plain = await ScreenshotReader(
      ocr: _Ocr(['Rs. 3 received from Test Payer Name. Just the kind']),
      extractor: extractor,
    ).read(Uint8List.fromList(utf8.encode('x')));
    expect(plain.looksLikeNotification, isFalse);

    expect(notificationNotReceipt, 'This looks like a notification, not a payment receipt');
  });
}
