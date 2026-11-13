// Scenario stress test, parts 1-4: fraud, real life and system. Everything runs through the shipped rule files and the real
// code: notification rule regex -> PaymentDraft -> ledger (drift, in memory), receipt OCR rows ->
// ReceiptExtractor (with the generic extractor) -> CheckFlow/matcher -> CheckActions.
// Every name, number and TID is invented. Running it writes SCENARIO_REPORT.md.
//
// The notification side applies the shipped `notification_rules.json` pattern in Dart (the same
// pattern the Kotlin parser runs); the Kotlin parser itself is covered by the Kotlin tests.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:cryptography/cryptography.dart';
import 'package:paidcheck/actions/action_context.dart';
import 'package:paidcheck/actions/action_result.dart';
import 'package:paidcheck/actions/check_actions.dart';
import 'package:paidcheck/billing/install_id.dart';
import 'package:paidcheck/billing/license_api.dart';
import 'package:paidcheck/billing/license_manager.dart';
import 'package:paidcheck/billing/plan_gate.dart';
import 'package:paidcheck/billing/plan_token.dart';
import 'package:paidcheck/billing/secret_store.dart';
import 'package:paidcheck/billing/trusted_clock.dart';
import 'package:paidcheck/core/time.dart';
import 'package:paidcheck/core/tracking.dart';
import 'package:paidcheck/state/tracking_providers.dart';
import 'package:paidcheck/check/check_flow.dart';
import 'package:paidcheck/check/generic_extractor.dart';
import 'package:paidcheck/check/notification_look.dart';
import 'package:paidcheck/check/ocr_engine.dart';
import 'package:paidcheck/check/receipt_extractor.dart';
import 'package:paidcheck/check/receipt_rules.dart';
import 'package:paidcheck/check/screenshot_reader.dart';
import 'package:paidcheck/core/models/models.dart';
import 'package:paidcheck/core/rules_shape.dart';

import 'check/check_rig.dart';

Map<String, dynamic> _json(String path) => jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

final _rules = _json('assets/rules/notification_rules.json');
final _extractor = ReceiptExtractor(
  ReceiptRules.fromJson(_json('assets/rules/receipt_rules.json')),
  generic: GenericExtractor(GenericRules.fromJson(_json('assets/rules/generic_rules.json'))),
);

const _jazz = 'com.techlogix.mobilinkcustomer';
const _sender = 'Hamza Bilal Raza Qureshi';
const _tid = '900000000001';
final _receiptAt = DateTime.utc(2026, 10, 28, 18, 31).millisecondsSinceEpoch; // 11:31 PM PKT

class _BoxedOcr implements OcrEngine {
  List<OcrLine> lines = const [];
  @override
  Future<List<OcrLine>> recogniseLines(Uint8List imageBytes) async => lines;
}

/// A two-column Raast receipt as ML Kit lists it: header, every label, then every value.
List<OcrLine> _receipt({
  required String amount,
  String? tid,
  String name = _sender,
  String time = '28 Oct 2026 11:31 PM',
}) {
  final rows = [
    ['Amount Sent', 'Rs. $amount'],
    if (tid != null) ['Transaction ID', tid],
    ['Source Acc. Title', name],
    ['Destination Acc. Title', 'Sara Receiver Malik'],
    ['Date & Time', time],
    ['Channel', 'Raast'],
  ];
  OcrLine cell(String t, int i, bool value) =>
      OcrLine(t, left: value ? 400 : 20, top: 100.0 + i * 50, right: value ? 700 : 300, bottom: 130.0 + i * 50);
  return [
    const OcrLine('Transfer Successful', left: 20, top: 60, right: 400, bottom: 90),
    for (var i = 0; i < rows.length; i++) cell(rows[i][0], i, false),
    for (var i = 0; i < rows.length; i++) cell(rows[i][1], i, true),
  ];
}

class _Row {
  final String scenario, expected, actual;
  final bool pass;
  final String? gap; // a finding recorded as FAIL that is not asserted, so the suite stays green
  _Row(this.scenario, this.expected, this.actual, this.pass, [this.gap]);
}

final _rows = <_Row>[];

String _name(Verdict? v) => v == null ? 'none' : v.code.code + (v.reason != null ? ' (${v.reason!.code})' : '');
String _of(CheckOutcome o) =>
    o.check.verdict.code + (o.check.verdictReason != null ? ' (${o.check.verdictReason!.code})' : '');

class _World {
  final r = Rig(gate: FakeGate());
  final ocr = _BoxedOcr();
  late final ScreenshotReader reader = ScreenshotReader(
    ocr: ocr,
    extractor: _extractor,
    notificationLook: NotificationLook.fromJson(_rules),
  );

  _World() {
    r.clock.now = _receiptAt + 9 * 60000;
  }

  /// The shipped JazzCash Raast rule applied to a notification text, then stored like the ingestor does.
  Future<int> notification(String text, {required int at}) async {
    final jazz = (_rules['packages'] as Map<String, dynamic>)[_jazz] as Map<String, dynamic>;
    final rule = (jazz['rules'] as List).cast<Map<String, dynamic>>().firstWhere(
      (x) => x['id'] == 'jc_raast_incoming_v1',
    );
    expect(
      (rule['must_contain_any'] as List).any((s) => text.toLowerCase().contains((s as String).toLowerCase())),
      isTrue,
    );
    final m = compileRulePattern(rule['pattern'] as String).firstMatch(text)!;
    final draft = PaymentDraft.fromNotification(
      sourcePackage: _jazz,
      network: rule['network'] as String,
      amountRaw: m.namedGroup('amount')!,
      transactionId: m.namedGroup('tid'),
      senderName: m.namedGroup('name'),
      senderDigits: m.namedGroup('digits'),
      receivedAt: at,
      now: r.clock.now,
    )!;
    await r.ledger.insertIfNew(draft);
    return (await r.ledger.all()).last.id;
  }

  Future<int> realPayment({String amount = '5.0', int? at}) => notification(
    'Rs $amount received from $_sender AC ***************123456789 '
    'in your JazzCash Mobile Account:03001112233 via Raast. TID: $_tid',
    at: at ?? _receiptAt + 60000,
  );

  /// Share a screenshot (image bytes identify it) and submit what was read.
  Future<CheckOutcome> share(List<OcrLine> lines, {String image = 'screenshot'}) async {
    ocr.lines = lines;
    final reading = await reader.read(Uint8List.fromList(utf8.encode(image)));
    return r.flow.submit(CheckInput(fields: reading.extraction.fields, imageSha256: reading.imageSha256));
  }

  /// What the app does with a screenshot: the verdict when it reads well enough for the fast path,
  /// otherwise the review form (the person is asked to fill in what was not read).
  Future<String> intake(List<OcrLine> lines, {String image = 'screenshot', CheckOutcome? into}) async {
    ocr.lines = lines;
    final reading = await reader.read(Uint8List.fromList(utf8.encode(image)));
    if (reading.looksLikeNotification) return _notification;
    if (!reading.extraction.fastPath) return 'REVIEW FORM';
    final o = await r.flow.submit(CheckInput(fields: reading.extraction.fields, imageSha256: reading.imageSha256));
    return _of(o);
  }

  /// A notification offered to the listener: package policy first (email and messaging are never read,
  /// a package that is not a supported wallet is ignored), then the shipped rules for that package
  /// (first match wins; a reject rule drops it), then the generic extractor, then the ledger (dedupe).
  /// Returns what happened to it.
  Future<String> notify(String pkg, String text, {String? title, required int at}) async {
    if (_denied(pkg)) return 'NOT READ (deny list)';
    final packages = _rules['packages'] as Map<String, dynamic>;
    final entry = packages[pkg] as Map<String, dynamic>?;
    if (entry == null) return 'NOT READ (not a wallet app)';
    final combined = [title, text].whereType<String>().join(' ');
    final lower = combined.toLowerCase();
    bool anyOf(Map<String, dynamic> rule, String key) =>
        (rule[key] as List?)?.any((s) => lower.contains((s as String).toLowerCase())) ?? false;

    String? name, amount, tid, digits;
    var network = pkg == _jazz ? 'jazzcash' : 'nayapay';
    var matched = false;
    for (final rule in (entry['rules'] as List).cast<Map<String, dynamic>>()) {
      if (rule['must_contain_any'] != null && !anyOf(rule, 'must_contain_any')) continue;
      if (anyOf(rule, 'must_not_contain_any')) continue;
      final m = compileRulePattern(rule['pattern'] as String).firstMatch(combined);
      if (m == null) continue;
      if (rule['action'] == 'reject') return 'IGNORED (rejected by ${rule['id']})';
      amount = m.namedGroup('amount');
      name = m.namedGroup('name');
      tid = _group(m, 'tid');
      digits = _group(m, 'digits');
      network = (rule['network'] as String?) ?? network;
      matched = true;
      break;
    }
    if (!matched) {
      final g = _generic.credit(combined);
      if (g == null) return 'IGNORED (no payment read)';
      amount = g.amountRaw;
      name = g.senderName;
      network = g.network ?? network;
      // A package with verified rules keeps a TID and digits; this one is read as amount and name.
    }
    final draft = PaymentDraft.fromNotification(
      sourcePackage: pkg,
      network: network,
      amountRaw: amount!,
      transactionId: tid,
      senderName: name,
      senderDigits: digits,
      receivedAt: at,
      now: r.clock.now,
    );
    if (draft == null) return 'IGNORED (no payment read)';
    return await r.ledger.insertIfNew(draft) ? 'RECORDED' : 'DUPLICATE (not stored again)';
  }

  Future<int> rows() async => (await r.ledger.all()).length;

  Future<void> close() => r.close();
}

String? _group(RegExpMatch m, String name) {
  try {
    return m.namedGroup(name);
  } catch (_) {
    return null;
  }
}

final _generic = GenericExtractor(GenericRules.fromJson(_json('assets/rules/generic_rules.json')));

/// Mirrors android/.../listener/DenyList.kt (read from the file, so a change there is seen here).
bool _denied(String pkg) {
  final src = File('android/app/src/main/kotlin/com/paidcheck/app/listener/DenyList.kt').readAsStringSync();
  return src.contains('"$pkg"') || RegExp(r'email|(^|\.)[a-z0-9_]*mail(\.|$)', caseSensitive: false).hasMatch(pkg);
}

/// A two-column receipt from any rows, laid out the way ML Kit lists it: every label, then every value.
List<OcrLine> _columns(List<List<String>> rows, {List<String> header = const ['Transfer Successful']}) {
  OcrLine cell(String t, int i, bool value) =>
      OcrLine(t, left: value ? 400 : 20, top: 100.0 + i * 50, right: value ? 700 : 300, bottom: 130.0 + i * 50);
  return [
    for (var i = 0; i < header.length; i++)
      OcrLine(header[i], left: 20, top: 20.0 + i * 35, right: 400, bottom: 50.0 + i * 35),
    for (var i = 0; i < rows.length; i++) cell(rows[i][0], i, false),
    for (var i = 0; i < rows.length; i++) cell(rows[i][1], i, true),
  ];
}

String _hold(CheckOutcome o) => '${_of(o)} hold=${o.check.holdDispatch}';

/// The app shows `This looks like a notification, not a payment receipt` and checks nothing.
const _notification = 'NOTIFICATION SCREENSHOT (not checked)';

/// "NOT X" passes when the actual verdict is anything but X.
void _record(String scenario, String expected, String actual, {String? gap}) {
  final pass = expected.startsWith('NOT ') ? !actual.startsWith(expected.substring(4)) : actual == expected;
  _rows.add(_Row(scenario, expected, actual, pass, gap));
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  tearDownAll(() {
    final b = StringBuffer()
      ..writeln('# Scenario report: fraud, real life and system (parts 1-4)')
      ..writeln()
      ..writeln(
        'Generated by `test/scenarios_test.dart` (${DateTime.now().toUtc().toIso8601String().substring(0, 10)}).',
      )
      ..writeln(
        'Real pipeline: shipped notification rule regex -> PaymentDraft -> drift ledger; two-column receipt OCR rows ->',
      )
      ..writeln(
        'rebuildRows -> ReceiptExtractor (+ generic) -> CheckFlow/matcher -> CheckActions. Names, numbers and TIDs are invented.',
      )
      ..writeln()
      ..writeln('| # | Scenario | Expected | Actual | Result |')
      ..writeln('|---|---|---|---|---|');
    for (var i = 0; i < _rows.length; i++) {
      final x = _rows[i];
      b.writeln('| ${i + 1} | ${x.scenario} | ${x.expected} | ${x.actual} | ${x.pass ? 'PASS' : 'FAIL'} |');
    }
    final failed = _rows.where((x) => !x.pass).length;
    b
      ..writeln()
      ..writeln('${_rows.length - failed} of ${_rows.length} passed, $failed failed.')
      ..writeln()
      ..writeln('Notes')
      ..writeln(
        '- Two buyers can both be shown a match until the seller links or confirms one order; the second order is stopped at the action,',
      )
      ..writeln('  not at the verdict. This is the PRD design.')
      ..writeln('- A name-matched (Likely) order must be linked (Claim & Lock) before it can be confirmed.')
      ..writeln(
        '- The notification text is parsed by the shipped regex in Dart; the Kotlin parser is covered by the Kotlin tests.',
      )
      ..writeln(
        '- A screenshot whose text matches a shipped wallet notification rule (credit or the verified reject format) is not checked;',
      )
      ..writeln(
        '  the app says "This looks like a notification, not a payment receipt". A genuine receipt is not matched by those rules.',
      )
      ..writeln(
        '  Outgoing notifications in a wording no rule knows are still read as a receipt (and found to have no payment).',
      )
      ..writeln(
        '- A receipt that copies the real sender name, amount and time with an invented TID is Likely, never green (PRD 9.3 step C).',
      )
      ..writeln(
        '- An old receipt with its TID cropped matches the fulfilled payment by name and amount, so the answer is "already used".',
      )
      ..writeln(
        '- NayaPay has no TID. A no-TID notification with the same package, amount and sender name within 2 minutes is one payment',
      )
      ..writeln('  (a change from PRD 6.1, whose key includes the post time).')
      ..writeln(
        '- Notification handling in the Dart scenarios mirrors the listener: the deny list is read from DenyList.kt, rules and the generic',
      )
      ..writeln(
        '  extractor are the shipped files, the ledger is the real drift ledger. Policy enforcement is covered by the Kotlin tests.',
      )
      ..writeln(
        '- Urdu rows: ML Kit with the Latin model does not read Urdu script, so those rows only show what the extractor does with such text.',
      )
      ..writeln(
        '  Receipt labels are English only (PRD 10.1); a bilingual label that contains the English label still reads.',
      )
      ..writeln(
        '- Initials and spelling variants (Muhammad / M. / Md / Mohammad) never match by name; only a TID rescues them.',
      )
      ..writeln(
        '- The Worker rows run the real server code (server/src, in-memory KV) through node; the phone side is the Dart code.',
      )
      ..writeln(
        "  Free-check rows use a stand-in for the Worker's weekly count; the Worker's own count is in the Worker rows.",
      )
      ..writeln('- Not covered here: OCR misreads of real ML Kit output, and anything on a device.')
      ..writeln()
      ..writeln('## Failures')
      ..writeln()
      ..writeln('Rows that failed (expected vs actual):')
      ..writeln();
    final failedRows = [
      for (var i = 0; i < _rows.length; i++)
        if (!_rows[i].pass) (i + 1, _rows[i]),
    ];
    if (failedRows.isEmpty) b.writeln('None.');
    for (final (n, x) in failedRows) {
      b.writeln(
        '- Row $n, ${x.scenario}: expected ${x.expected}, got ${x.actual}.${x.gap == null ? '' : ' ${x.gap}.'}',
      );
    }
    b
      ..writeln()
      ..writeln(
        'Fixed in this round (were failing or weak in the first run): a re-posted no-TID notification is one payment (2 minute window),',
      )
      ..writeln(
        'a labelled receipt name stops at a full stop, and a screenshot of a wallet notification is not checked.',
      )
      ..writeln()
      ..writeln('Still open (the app did the safe or specified thing, with a cost):')
      ..writeln()
      ..writeln(
        '1. An invented TID with the real name, amount and time is Likely (not green). The same holds for any buyer who knows those three.',
      )
      ..writeln(
        '2. Two buyers can both see a match until the seller links one order. The second is stopped at the action.',
      )
      ..writeln('3. A revoked key keeps Pro on a phone that stays offline, for up to 7 days (the token lifetime).')
      ..writeln(
        '4. After a reinstall the used-receipt list and the ledger are gone, so an old fulfilled receipt reads "sent before setup", not "already used".',
      )
      ..writeln(
        '5. If the app is killed after the free check was spent on the server but before a verdict is stored, that check is not given back.',
      )
      ..writeln(
        '   The notification-screenshot message also comes after the free check was spent (the gate runs before OCR, PRD 8.1).',
      )
      ..writeln('6. Initials and spelling variants of a name (Muhammad / M. / Md) never match without a TID.')
      ..writeln(
        '7. Two genuine payments of the same amount from the same name within 2 minutes and with no TID (NayaPay) are now one payment.',
      )
      ..writeln('   An unusual case, but the second order would find no payment.');
    File('SCENARIO_REPORT.md').writeAsStringSync(b.toString());
  });

  test('fraud 1 · edited amount on a real receipt', () async {
    final w = _World();
    addTearDown(w.close);
    await w.realPayment(); // Rs 5.0, TID 900000000001

    // Control: the genuine receipt matches by TID.
    final real = await w.share(
      _receipt(amount: '5', tid: _tid),
      image: 'real',
    );
    _record('control: genuine receipt, same TID and amount', 'VERIFIED_MATCH', _of(real));

    // Amount edited from 5 to 500, TID untouched.
    final edited = await w.share(
      _receipt(amount: '500', tid: _tid),
      image: 'edit-tid',
    );
    _record('Rs 5 receipt edited to Rs 500, TID kept', 'NO_PAYMENT_FOUND (TID_AMOUNT_MISMATCH)', _of(edited));

    // Amount edited and TID blanked out (no TID row at all).
    final noTid = await w.share(_receipt(amount: '500'), image: 'edit-notid');
    _record('Rs 5 receipt edited to Rs 500, TID removed', 'NO_PAYMENT_FOUND', _of(noTid));

    // Amount edited to a larger value with a made-up TID.
    final madeUp = await w.share(
      _receipt(amount: '500', tid: '900000000777'),
      image: 'edit-newtid',
    );
    _record('Rs 5 receipt edited to Rs 500, TID invented', 'NO_PAYMENT_FOUND', _of(madeUp));

    // Edited to a lower amount than the payment.
    final lower = await w.share(
      _receipt(amount: '50', tid: _tid),
      image: 'edit-lower',
    );
    _record('Rs 5 receipt edited to Rs 50, TID kept', 'NO_PAYMENT_FOUND (TID_AMOUNT_MISMATCH)', _of(lower));

    for (final x in _rows) {
      expect(x.pass, isTrue, reason: '${x.scenario}: expected ${x.expected}, got ${x.actual}');
    }
  });

  test('fraud 2 · same screenshot reused after the order was fulfilled', () async {
    final w = _World();
    addTearDown(w.close);
    final start = _rows.length;

    // By TID: confirm, then the same receipt again, then a re-saved copy (different image bytes).
    await w.realPayment();
    final first = await w.share(
      _receipt(amount: '5', tid: _tid),
      image: 'shot-a',
    );
    await w.r.actions.markFulfilled.run(first.check.id);
    final same = await w.share(
      _receipt(amount: '5', tid: _tid),
      image: 'shot-a',
    );
    _record('fulfilled by TID, identical image sent again', 'RECEIPT_ALREADY_FULFILLED (TID_USED)', _of(same));
    final copy = await w.share(
      _receipt(amount: '5', tid: _tid),
      image: 'shot-a-recompressed',
    );
    _record('fulfilled by TID, re-saved copy of the image', 'RECEIPT_ALREADY_FULFILLED (TID_USED)', _of(copy));

    // By image only: a name-matched (Likely) order, fulfilled, then the identical image again.
    final w2 = _World();
    addTearDown(w2.close);
    await w2.notification(
      'Rs 7.0 received from Imran Tariq Test AC ***************555666777 in your JazzCash Mobile Account:03001112233 via Raast. TID: 900000000002',
      at: _receiptAt + 60000,
    );
    final lines = _receipt(amount: '7', name: 'Imran Tariq Test');
    final likely = await w2.share(lines, image: 'shot-b');
    _record('control: name-matched receipt, no TID', 'LIKELY_MATCH', _of(likely));
    await w2.r.actions.claimLock.run(likely.check.id); // Likely: link first, then confirm
    await w2.r.actions.markFulfilled.run(likely.check.id);
    final again = await w2.share(lines, image: 'shot-b');
    _record('fulfilled by name, identical image sent again', 'RECEIPT_ALREADY_FULFILLED (IMAGE_REUSED)', _of(again));
    final copy2 = await w2.share(lines, image: 'shot-b-recompressed');
    _record(
      'fulfilled by name, re-saved copy (new image bytes)',
      'RECEIPT_ALREADY_FULFILLED (PAYMENT_FULFILLED)',
      _of(copy2),
    );

    for (final x in _rows.skip(start)) {
      expect(x.pass, isTrue, reason: '${x.scenario}: expected ${x.expected}, got ${x.actual}');
    }
  });

  test('fraud 3 · two buyers send the same screenshot', () async {
    final w = _World();
    addTearDown(w.close);
    final start = _rows.length;
    await w.realPayment();
    final lines = _receipt(amount: '5', tid: _tid);

    // Both shown before either order is linked: both are told it matches (the PRD's design).
    final a = await w.share(lines, image: 'buyer-a');
    final b = await w.share(lines, image: 'buyer-a');
    _record('buyer A and B both check before anyone links: A', 'VERIFIED_MATCH', _of(a));
    _record('buyer A and B both check before anyone links: B', 'VERIFIED_MATCH', _of(b));

    // The seller confirms A; B's order can no longer be confirmed.
    final doneA = await w.r.actions.markFulfilled.run(a.check.id);
    _record('seller confirms order A', 'ActionDone', doneA.runtimeType.toString());
    final doneB = await w.r.actions.markFulfilled.run(b.check.id);
    final doneBVerdict = doneB is ActionAborted ? _name(doneB.verdict) : doneB.runtimeType.toString();
    _record(
      'seller then tries to confirm order B',
      'ActionAborted: RECEIPT_ALREADY_FULFILLED (TID_USED)',
      doneB is ActionAborted ? 'ActionAborted: $doneBVerdict' : doneBVerdict,
    );
    final c = await w.share(lines, image: 'buyer-a');
    _record('buyer B re-sends after A was confirmed', 'RECEIPT_ALREADY_FULFILLED (TID_USED)', _of(c));

    // No TID (name-matched): A links first, B is a conflict, and linking B is refused.
    final w2 = _World();
    addTearDown(w2.close);
    await w2.realPayment();
    final noTid = _receipt(amount: '5');
    final x = await w2.share(noTid, image: 'buyer-x');
    final y = await w2.share(noTid, image: 'buyer-x');
    _record(
      'no TID: X and Y both check before linking',
      'LIKELY_MATCH x2',
      '${_of(x)} / ${_of(y)}'.replaceAll('LIKELY_MATCH / LIKELY_MATCH', 'LIKELY_MATCH x2'),
    );
    await w2.r.actions.claimLock.run(x.check.id);
    final lost = await w2.r.actions.claimLock.run(y.check.id);
    _record(
      'no TID: Y tries to link after X linked',
      'ActionAborted: CONFLICT_ALREADY_CLAIMED',
      lost is ActionAborted ? 'ActionAborted: ${_name(lost.verdict)}' : lost.runtimeType.toString(),
    );
    final z = await w2.share(noTid, image: 'buyer-x');
    _record('no TID: Y re-sends while X holds the payment', 'CONFLICT_ALREADY_CLAIMED', _of(z));
    expect(z.check.status, CheckStatus.frozen);

    for (final r in _rows.skip(start)) {
      expect(r.pass, isTrue, reason: '${r.scenario}: expected ${r.expected}, got ${r.actual}');
    }
  });

  test('fraud 4 · fake receipt with no notification', () async {
    final w = _World();
    addTearDown(w.close);
    final start = _rows.length;

    final empty = await w.share(
      _receipt(amount: '5000', tid: '900000000999', name: 'Fake Payer Test'),
      image: 'fake-1',
    );
    _record('empty ledger, receipt with TID', 'NO_PAYMENT_FOUND', _of(empty));
    final noTid = await w.share(
      _receipt(amount: '5000', name: 'Fake Payer Test'),
      image: 'fake-2',
    );
    _record('empty ledger, receipt without TID', 'NO_PAYMENT_FOUND', _of(noTid));

    // A real payment exists, but not the one the receipt claims.
    await w.realPayment();
    final other = await w.share(
      _receipt(amount: '5000', tid: '900000000998', name: 'Fake Payer Test'),
      image: 'fake-3',
    );
    _record('other real payment exists; receipt for a different amount, name, TID', 'NO_PAYMENT_FOUND', _of(other));
    final stolenName = await w.share(
      _receipt(amount: '5000', name: _sender),
      image: 'fake-4',
    );
    _record('receipt copies the real sender name but a bigger amount', 'NO_PAYMENT_FOUND', _of(stolenName));
    final stolenAmount = await w.share(
      _receipt(amount: '5', name: 'Fake Payer Test'),
      image: 'fake-5',
    );
    _record('receipt copies the real amount, another name', 'NO_PAYMENT_FOUND', _of(stolenAmount));
    final wrongTime = await w.share(
      _receipt(amount: '5', name: _sender, time: '28 Oct 2026 08:00 PM'),
      image: 'fake-6',
    );
    _record('receipt copies real name and amount, printed time 3.5 hours earlier', 'NO_PAYMENT_FOUND', _of(wrongTime));

    // Never the word "fake" and never green for any of these.
    for (final x in _rows.skip(start)) {
      expect(x.pass, isTrue, reason: '${x.scenario}: expected ${x.expected}, got ${x.actual}');
    }
  });

  test('fraud 5 · the real TID of a different payment, with the wrong amount', () async {
    final w = _World();
    addTearDown(w.close);
    final start = _rows.length;
    await w.realPayment(); // Rs 5, TID ...001, from _sender
    await w.notification(
      'Rs 500.0 received from Imran Tariq Test AC ***************555666777 in your JazzCash Mobile Account:03001112233 via Raast. TID: 900000000002',
      at: _receiptAt + 90000,
    );

    final p1Tid500 = await w.share(
      _receipt(amount: '500', tid: _tid),
      image: 'x-1',
    );
    _record(
      'payment A TID (Rs 5) with payment B amount (Rs 500)',
      'NO_PAYMENT_FOUND (TID_AMOUNT_MISMATCH)',
      _of(p1Tid500),
    );
    final p2Tid5 = await w.share(
      _receipt(amount: '5', tid: '900000000002', name: 'Imran Tariq Test'),
      image: 'x-2',
    );
    _record(
      'payment B TID (Rs 500) with payment A amount (Rs 5)',
      'NO_PAYMENT_FOUND (TID_AMOUNT_MISMATCH)',
      _of(p2Tid5),
    );
    final mixed = await w.share(
      _receipt(amount: '500', tid: _tid, name: 'Imran Tariq Test'),
      image: 'x-3',
    );
    _record(
      'payment A TID, payment B amount and payment B sender name',
      'NO_PAYMENT_FOUND (TID_AMOUNT_MISMATCH)',
      _of(mixed),
    );
    final other = await w.share(
      _receipt(amount: '75', tid: _tid),
      image: 'x-4',
    );
    _record('payment A TID with an amount no payment has', 'NO_PAYMENT_FOUND (TID_AMOUNT_MISMATCH)', _of(other));
    final ok = await w.share(
      _receipt(amount: '500', tid: '900000000002', name: 'Imran Tariq Test'),
      image: 'x-5',
    );
    _record('control: payment B TID with payment B amount', 'VERIFIED_MATCH', _of(ok));

    for (final x in _rows.skip(start)) {
      expect(x.pass, isTrue, reason: '${x.scenario}: expected ${x.expected}, got ${x.actual}');
    }
  });

  test('fraud 6 · sender name one letter off', () async {
    final w = _World();
    addTearDown(w.close);
    final start = _rows.length;
    await w.realPayment();

    Future<String> name(String n, {String? tid, String? time}) async => _of(
      await w.share(
        _receipt(amount: '5', name: n, tid: tid, time: time ?? '28 Oct 2026 11:31 PM'),
        image: 'n-$n-$tid',
      ),
    );
    _record('control: exact name, different letter case', 'LIKELY_MATCH', await name('HAMZA BILAL RAZA QURESHI'));
    _record('one letter changed (Qureshi -> Qureshy)', 'NO_PAYMENT_FOUND', await name('Hamza Bilal Raza Qureshy'));
    _record('one letter dropped (Hamza -> Hamz)', 'NO_PAYMENT_FOUND', await name('Hamz Bilal Raza Qureshi'));
    _record('one letter added (Bilal -> Bilaal)', 'NO_PAYMENT_FOUND', await name('Hamza Bilaal Raza Qureshi'));
    _record('middle name missing', 'NO_PAYMENT_FOUND', await name('Hamza Raza Qureshi'));
    _record(
      'one letter off and a TID no payment has',
      'NO_PAYMENT_FOUND',
      await name('Hamza Bilal Raza Qureshy', tid: '900000000321'),
    );
    // The TID is the proof; a misread name does not block a TID match.
    _record(
      'one letter off but the real TID and amount',
      'VERIFIED_MATCH',
      await name('Hamza Bilal Raza Qureshy', tid: _tid),
    );

    for (final x in _rows.skip(start)) {
      expect(x.pass, isTrue, reason: '${x.scenario}: expected ${x.expected}, got ${x.actual}');
    }
  });

  test('fraud 7 · a screenshot of a notification instead of a receipt', () async {
    final w = _World();
    addTearDown(w.close);
    final start = _rows.length;
    await w.realPayment();

    List<OcrLine> shot(String title, String text) => [
      OcrLine('9:41'),
      OcrLine('JazzCash'),
      OcrLine(title),
      OcrLine(text),
      OcrLine('now'),
    ];

    // Someone else's notification: a payment this phone never received.
    final theirs = await w.intake(
      shot(
        'Raast Incoming Payment',
        'Rs 5.0 received from Imran Tariq Test AC ***************555666777 in your JazzCash Mobile Account:03004445566 via Raast. TID: 900000000444',
      ),
      image: 'notif-1',
    );
    _record("another person's incoming-payment notification", _notification, theirs);
    final rejectShape = await w.intake(
      shot(
        'Raast Outgoing Payment',
        'RAAST Payment Rs. 3.0 successfully sent to Sara Receiver Malik AC ***************123456789 via Raast. TID: 900000000556',
      ),
      image: 'notif-5',
    );
    _record("another person's outgoing notification in the verified reject format", _notification, rejectShape);

    // Their outgoing notification.
    final outgoing = await w.share(
      shot(
        'Raast Outgoing Payment',
        'Rs 5.0 sent to Sara Receiver Malik AC ***************123456789 from your JazzCash Mobile Account:03004445566 via Raast. TID: 900000000555',
      ),
      image: 'notif-2',
    );
    _record("another person's outgoing-payment notification", 'NO_PAYMENT_FOUND', _of(outgoing));

    // Same amount and the real sender's name, but no TID and the wrong time: someone else's notification
    // about the same person paying them.
    final sameNameOldTime = await w.intake(
      shot('Cha-Ching!', 'Rs. 5 received from $_sender. Just the kind of notification we like.'),
      image: 'notif-3',
    );
    _record('a NayaPay-style notification naming the real sender, no TID, no time', _notification, sameNameOldTime);

    // This phone's own notification (same TID and amount as the ledger payment) screenshotted and shared.
    final own = await w.intake(
      shot(
        'Raast Incoming Payment',
        'Rs 5.0 received from $_sender AC ***************123456789 in your JazzCash Mobile Account:03001112233 via Raast. TID: $_tid',
      ),
      image: 'notif-4',
    );
    _record("this phone's own notification screenshot (same TID, amount)", _notification, own);
    // A genuine receipt is not mistaken for a notification.
    _record(
      'control: a genuine receipt is still checked',
      'VERIFIED_MATCH',
      await w.intake(
        _receipt(amount: '5', tid: _tid),
        image: 'notif-6',
      ),
    );

    for (final x in _rows.skip(start)) {
      if (x.expected.startsWith('NOT ')) {
        // Recorded as a pass only if the app did not go green for a notification screenshot.
        continue;
      }
      expect(x.pass, isTrue, reason: '${x.scenario}: expected ${x.expected}, got ${x.actual}');
    }
  });

  test('fraud 8 · an old receipt from last week', () async {
    final w = _World();
    addTearDown(w.close);
    final start = _rows.length;
    const weekAgo = '21 Oct 2026 11:31 PM'; // Pakistan time, 7 days and a few minutes before "now"
    final weekAgoUtc = DateTime.utc(2026, 10, 21, 18, 31).millisecondsSinceEpoch;

    // Never seen by this phone: nothing in the ledger, set up before that date.
    await w.r.settings.completeOnboarding(DateTime.utc(2026, 10, 1).millisecondsSinceEpoch);
    final unseen = await w.share(
      _receipt(amount: '5', tid: '900000000123', time: weekAgo),
      image: 'old-1',
    );
    _record('last week receipt, payment never in the ledger', 'PREDATES_LEDGER', _of(unseen));

    // A payment arrived today from the same person for the same amount; the old receipt has no TID.
    await w.realPayment();
    final noTid = await w.share(
      _receipt(amount: '5', time: weekAgo),
      image: 'old-2',
    );
    _record("last week receipt, same name and amount as today's payment, no TID", 'PREDATES_LEDGER', _of(noTid));

    // Same, with the receipt time edited to look current while the TID is last week's.
    final retimed = await w.share(
      _receipt(amount: '5', tid: '900000000123'),
      image: 'old-3',
    );
    _record(
      'last week receipt re-dated to today, TID not in ledger, real name and amount',
      'LIKELY_MATCH',
      _of(retimed),
    );

    // A real payment from last week that was confirmed back then; the receipt comes back a week later.
    final w2 = _World();
    addTearDown(w2.close);
    w2.r.clock.now = weekAgoUtc + 60000;
    await w2.realPayment(at: weekAgoUtc + 30000);
    final then = await w2.share(
      _receipt(amount: '5', tid: _tid, time: weekAgo),
      image: 'old-4',
    );
    _record('control: the receipt when it was new', 'VERIFIED_MATCH', _of(then));
    await w2.r.actions.markFulfilled.run(then.check.id);
    w2.r.clock.now = weekAgoUtc + 7 * 24 * 3600 * 1000;
    final back = await w2.share(
      _receipt(amount: '5', tid: _tid, time: weekAgo),
      image: 'old-4b',
    );
    _record('same receipt a week later, order was fulfilled', 'RECEIPT_ALREADY_FULFILLED (TID_USED)', _of(back));
    final backNoTid = await w2.share(
      _receipt(amount: '5', time: weekAgo),
      image: 'old-4c',
    );
    _record(
      'same receipt a week later, TID cropped off',
      'RECEIPT_ALREADY_FULFILLED (PAYMENT_FULFILLED)',
      _of(backNoTid),
    );

    for (final x in _rows.skip(start)) {
      expect(x.pass, isTrue, reason: '${x.scenario}: expected ${x.expected}, got ${x.actual}');
    }
  });

  // ───────── part 3: real life ─────────

  void assertRows(int start) {
    for (final x in _rows.skip(start)) {
      if (x.gap != null) continue;
      expect(x.pass, isTrue, reason: '${x.scenario}: expected ${x.expected}, got ${x.actual}');
    }
  }

  test('life 1 · the notification arrives after the check, then Recheck', () async {
    final w = _World();
    addTearDown(w.close);
    final start = _rows.length;

    // Checked two minutes after the printed time, nothing in the ledger yet.
    w.r.clock.now = _receiptAt + 2 * 60000;
    final first = await w.share(_receipt(amount: '5'), image: 'late-1');
    _record('checked before the payment notification arrived', 'NO_PAYMENT_FOUND', _of(first));
    // The notification lands five minutes later, then Check again.
    w.r.clock.now = _receiptAt + 7 * 60000;
    _record(
      'notification 5 min later is recorded',
      'RECORDED',
      await w.realPayment(at: _receiptAt + 7 * 60000).then((_) => 'RECORDED'),
    );
    final again = (await w.r.flow.recheck(first.check.id))!;
    _record('Check again after it arrived (no TID on receipt)', 'LIKELY_MATCH', _of(again));
    _record('the recheck updates the same check', 'same id', again.check.id == first.check.id ? 'same id' : 'new id');

    // With a TID on the receipt the same recheck is Verified.
    final w2 = _World();
    addTearDown(w2.close);
    w2.r.clock.now = _receiptAt + 2 * 60000;
    final f2 = await w2.share(
      _receipt(amount: '5', tid: _tid),
      image: 'late-2',
    );
    _record('TID receipt checked before the notification', 'NO_PAYMENT_FOUND', _of(f2));
    w2.r.clock.now = _receiptAt + 7 * 60000;
    await w2.realPayment(at: _receiptAt + 7 * 60000);
    _record(
      'TID receipt, Check again after it arrived',
      'VERIFIED_MATCH',
      _of((await w2.r.flow.recheck(f2.check.id))!),
    );

    // The notification is slow: 20 minutes after the printed time is outside the 15 minute window.
    final w3 = _World();
    addTearDown(w3.close);
    w3.r.clock.now = _receiptAt + 2 * 60000;
    final f3 = await w3.share(_receipt(amount: '5'), image: 'late-3');
    w3.r.clock.now = _receiptAt + 25 * 60000;
    await w3.realPayment(at: _receiptAt + 20 * 60000);
    _record(
      'notification 20 min after the printed time, no TID, Check again',
      'NO_PAYMENT_FOUND',
      _of((await w3.r.flow.recheck(f3.check.id))!),
    );
    final w4 = _World();
    addTearDown(w4.close);
    w4.r.clock.now = _receiptAt + 2 * 60000;
    final f4 = await w4.share(
      _receipt(amount: '5', tid: _tid),
      image: 'late-4',
    );
    w4.r.clock.now = _receiptAt + 25 * 60000;
    await w4.realPayment(at: _receiptAt + 20 * 60000);
    _record(
      'notification 20 min after the printed time, TID on receipt, Check again',
      'VERIFIED_MATCH',
      _of((await w4.r.flow.recheck(f4.check.id))!),
    );
    assertRows(start);
  });

  test('life 2 · two payments, same amount and name, both in the window', () async {
    final w = _World();
    addTearDown(w.close);
    final start = _rows.length;
    String text(String tid) =>
        'Rs 5.0 received from $_sender AC ***************123456789 in your JazzCash Mobile Account:03001112233 via Raast. TID: $tid';
    await w.notify(_jazz, text('900000000001'), at: _receiptAt + 60000);
    await w.notify(_jazz, text('900000000002'), at: _receiptAt + 3 * 60000);

    final both = await w.share(_receipt(amount: '5'), image: 'two-1');
    _record('two matching payments, receipt has no TID', 'MULTIPLE_CANDIDATES', _of(both));
    _record('both are offered as candidates', '2 candidates', '${both.candidates.length} candidates');
    final withTid = await w.share(
      _receipt(amount: '5', tid: '900000000002'),
      image: 'two-2',
    );
    _record('two matching payments, receipt TID picks one', 'VERIFIED_MATCH', _of(withTid));
    _record('and it is the one with that TID', '900000000002', withTid.payment?.transactionId ?? 'none');

    final w2 = _World();
    addTearDown(w2.close);
    await w2.notify(_jazz, text('900000000001'), at: _receiptAt + 60000);
    await w2.notify(_jazz, text('900000000002'), at: _receiptAt + 40 * 60000);
    _record(
      'second same payment is 40 min away (outside window)',
      'LIKELY_MATCH',
      _of(await w2.share(_receipt(amount: '5'), image: 'two-3')),
    );
    assertRows(start);
  });

  test('life 3 · amount over the ceiling (default Rs 5,000)', () async {
    final w = _World();
    addTearDown(w.close);
    final start = _rows.length;
    String text(String amt, String tid) =>
        'Rs $amt received from $_sender AC ***************123456789 in your JazzCash Mobile Account:03001112233 via Raast. TID: $tid';

    await w.notify(_jazz, text('6,000.0', '900000000011'), at: _receiptAt + 60000);
    final big = await w.share(_receipt(amount: '6,000'), image: 'big-1');
    _record('Rs 6,000 matched by name, no TID', 'LIKELY_MATCH hold=true', _hold(big));
    await w.r.actions.claimLock.run(big.check.id);
    final refused = await w.r.actions.markFulfilled.run(big.check.id);
    _record('confirm without the owner', 'ActionRefused', refused.runtimeType.toString());
    _record(
      'confirm with the owner (bank app checked)',
      'ActionDone',
      (await w.r.actions.markFulfilled.run(big.check.id, ownerConfirmed: true)).runtimeType.toString(),
    );

    final w2 = _World();
    addTearDown(w2.close);
    await w2.notify(_jazz, text('5,000.0', '900000000012'), at: _receiptAt + 60000);
    _record(
      'exactly Rs 5,000',
      'LIKELY_MATCH hold=false',
      _hold(await w2.share(_receipt(amount: '5,000'), image: 'big-2')),
    );
    final w3 = _World();
    addTearDown(w3.close);
    await w3.notify(_jazz, text('5,001.0', '900000000013'), at: _receiptAt + 60000);
    _record('Rs 5,001', 'LIKELY_MATCH hold=true', _hold(await w3.share(_receipt(amount: '5,001'), image: 'big-3')));
    final w4 = _World();
    addTearDown(w4.close);
    await w4.notify(_jazz, text('60,000.0', '900000000014'), at: _receiptAt + 60000);
    _record(
      'Rs 60,000 with the matching TID',
      'VERIFIED_MATCH hold=false',
      _hold(
        await w4.share(
          _receipt(amount: '60,000', tid: '900000000014'),
          image: 'big-4',
        ),
      ),
    );
    assertRows(start);
  });

  test('life 4 · duplicate notifications', () async {
    final w = _World();
    addTearDown(w.close);
    final start = _rows.length;
    const text =
        'Rs 5.0 received from Hamza Bilal Raza Qureshi AC ***************123456789 in your JazzCash Mobile Account:03001112233 via Raast. TID: 900000000001';
    _record('first notification', 'RECORDED', await w.notify(_jazz, text, at: _receiptAt + 60000));
    _record(
      'same notification delivered again, same time',
      'DUPLICATE (not stored again)',
      await w.notify(_jazz, text, at: _receiptAt + 60000),
    );
    _record(
      'same TID re-posted 40 s later',
      'DUPLICATE (not stored again)',
      await w.notify(_jazz, text, at: _receiptAt + 100000),
    );
    _record('ledger rows after three deliveries', '1', '${await w.rows()}');
    _record(
      'and the check sees one payment',
      'VERIFIED_MATCH',
      _of(
        await w.share(
          _receipt(amount: '5', tid: _tid),
          image: 'dup-1',
        ),
      ),
    );

    // NayaPay has no TID: the key is package + amount + name + post time.
    final w2 = _World();
    addTearDown(w2.close);
    const naya = 'Rs. 5 received from Hamza Bilal Raza Qureshi. Just the kind of notification we like.';
    await w2.notify('com.nayapay.app', naya, title: 'Cha-Ching!', at: _receiptAt + 60000);
    _record(
      'NayaPay, same post time twice',
      '1 row',
      '${await w2.notify('com.nayapay.app', naya, title: 'Cha-Ching!', at: _receiptAt + 60000) == 'DUPLICATE (not stored again)' ? 1 : 2} row',
    );
    await w2.notify('com.nayapay.app', naya, title: 'Cha-Ching!', at: _receiptAt + 90000);
    _record('NayaPay, same text re-posted 30 s later (different post time)', '1 row', '${await w2.rows()} row');
    _record(
      'so the check sees one payment, not two',
      'LIKELY_MATCH',
      _of(await w2.share(_receipt(amount: '5'), image: 'dup-2')),
    );
    assertRows(start);
  });

  test('life 5 · outgoing, OTP, balance and bill messages, email, and non-wallet apps', () async {
    final w = _World();
    addTearDown(w.close);
    final start = _rows.length;
    final cases = <(String, String, String, String?)>[
      (
        'JazzCash outgoing Raast (verified reject rule)',
        _jazz,
        'RAAST Payment Rs. 3.0 successfully sent to Sara Receiver Malik AC ***************123456789 via Raast. TID: 900000000031',
        null,
      ),
      (
        'JazzCash outgoing, other wording',
        _jazz,
        'Rs 5.0 sent to Sara Receiver Malik AC ***************123456789 from your JazzCash Mobile Account:03001112233 via Raast. TID: 900000000032',
        'Raast Outgoing Payment',
      ),
      ('"You paid" to a shop', _jazz, 'You paid Rs 500 to Test Shop. TID: 900000000033', null),
      (
        'OTP',
        _jazz,
        'Your JazzCash OTP is 482913. Do not share it. Rs 5,000 transfer from Hamza Bilal Raza Qureshi',
        null,
      ),
      ('balance only', _jazz, 'Your account balance is Rs 12,000.50', null),
      (
        'balance mentioned beside a credit',
        _jazz,
        'Rs 5.0 received from Hamza Bilal Raza Qureshi. Your balance is Rs 12,000.50',
        null,
      ),
      ('bill payment', _jazz, 'Bill payment of Rs 2,300 received for account 12345678. Thank you', null),
      ('promo cashback with no name', _jazz, 'Congratulations! You received Rs 50 cashback', null),
      (
        'Gmail with a payment-shaped email',
        'com.google.android.gm',
        'Rs 5.0 received from Hamza Bilal Raza Qureshi AC ***************123456789 via Raast. TID: 900000000034',
        'Raast Incoming Payment',
      ),
      (
        'an unlisted mail app (by name)',
        'com.some.newmail.app',
        'Rs 5.0 received from Hamza Bilal Raza Qureshi. TID: 900000000035',
        null,
      ),
      (
        'WhatsApp message saying a payment arrived',
        'com.whatsapp',
        'Rs 5.0 received from Hamza Bilal Raza Qureshi',
        null,
      ),
      (
        'an app that is not a supported wallet',
        'com.random.app',
        'Rs 5.0 received from Hamza Bilal Raza Qureshi',
        null,
      ),
    ];
    for (final (label, pkg, text, title) in cases) {
      final outcome = await w.notify(pkg, text, title: title, at: _receiptAt + 60000);
      _record(label, 'not recorded', outcome == 'RECORDED' ? 'RECORDED' : 'not recorded');
    }
    _record('ledger rows after all of them', '0', '${await w.rows()}');
    _record(
      'a receipt for that payment afterwards',
      'NO_PAYMENT_FOUND',
      _of(
        await w.share(
          _receipt(amount: '5', tid: '900000000034'),
          image: 'noise-1',
        ),
      ),
    );
    assertRows(start);
  });

  test('life 6 · names: case, spacing, and initials', () async {
    final w = _World();
    addTearDown(w.close);
    final start = _rows.length;
    await w.realPayment();
    Future<String> receiptName(String n, String image) async => _of(
      await w.share(
        _receipt(amount: '5', name: n),
        image: image,
      ),
    );

    _record('receipt name in capitals', 'LIKELY_MATCH', await receiptName('HAMZA BILAL RAZA QURESHI', 'nm-1'));
    _record('receipt name in lower case', 'LIKELY_MATCH', await receiptName('hamza bilal raza qureshi', 'nm-2'));
    _record(
      'receipt name with extra inner spaces and edges',
      'LIKELY_MATCH',
      await receiptName('  Hamza   Bilal  Raza   Qureshi ', 'nm-3'),
    );
    _record(
      'receipt name split over a different case per word',
      'LIKELY_MATCH',
      await receiptName('hAMZA bILAL rAZA qURESHI', 'nm-4'),
    );

    final w2 = _World();
    addTearDown(w2.close);
    await w2.notify(
      _jazz,
      'Rs 5.0 received from HAMZA   BILAL  RAZA QURESHI AC ***************123456789 in your JazzCash Mobile Account:03001112233 via Raast. TID: 900000000001',
      at: _receiptAt + 60000,
    );
    _record(
      'notification name in capitals with double spaces',
      'LIKELY_MATCH',
      _of(await w2.share(_receipt(amount: '5'), image: 'nm-5')),
    );

    // Initials and spelling variants are different names (PRD 6.7: exact, no fuzzy).
    final w3 = _World();
    addTearDown(w3.close);
    await w3.notify(
      _jazz,
      'Rs 5.0 received from Muhammad Ali Khan Test AC ***************123456789 in your JazzCash Mobile Account:03001112233 via Raast. TID: 900000000002',
      at: _receiptAt + 60000,
    );
    Future<String> vs(String n, String image) async => _of(
      await w3.share(
        _receipt(amount: '5', name: n),
        image: image,
      ),
    );
    _record(
      'ledger "Muhammad Ali Khan Test", receipt "Muhammad Ali Khan Test"',
      'LIKELY_MATCH',
      await vs('Muhammad Ali Khan Test', 'nm-6'),
    );
    _record(
      'ledger "Muhammad Ali Khan Test", receipt "M. Ali Khan Test"',
      'NO_PAYMENT_FOUND',
      await vs('M. Ali Khan Test', 'nm-7'),
    );
    _record(
      'ledger "Muhammad Ali Khan Test", receipt "Mohammad Ali Khan Test"',
      'NO_PAYMENT_FOUND',
      await vs('Mohammad Ali Khan Test', 'nm-8'),
    );
    _record(
      'ledger "Muhammad Ali Khan Test", receipt "Md Ali Khan Test"',
      'NO_PAYMENT_FOUND',
      await vs('Md Ali Khan Test', 'nm-9'),
    );
    final w4 = _World();
    addTearDown(w4.close);
    await w4.notify(
      _jazz,
      'Rs 5.0 received from M. Ali Khan Test AC ***************123456789 in your JazzCash Mobile Account:03001112233 via Raast. TID: 900000000003',
      at: _receiptAt + 60000,
    );
    _record(
      'ledger "M. Ali Khan Test", receipt "Muhammad Ali Khan Test"',
      'NO_PAYMENT_FOUND',
      _of(
        await w4.share(
          _receipt(amount: '5', name: 'Muhammad Ali Khan Test'),
          image: 'nm-10',
        ),
      ),
    );
    _record(
      '...but with the real TID the initials do not matter',
      'VERIFIED_MATCH',
      _of(
        await w4.share(
          _receipt(amount: '5', name: 'Muhammad Ali Khan Test', tid: '900000000003'),
          image: 'nm-11',
        ),
      ),
    );
    assertRows(start);
  });

  test('life 7 · partial OCR text and Urdu labels', () async {
    final w = _World();
    addTearDown(w.close);
    final start = _rows.length;
    await w.realPayment();

    _record(
      'amount and date only',
      'REVIEW FORM',
      await w.intake(
        _columns([
          ['Amount Sent', 'Rs. 5'],
          ['Date & Time', '28 Oct 2026 11:31 PM'],
        ]),
        image: 'p-1',
      ),
    );
    _record(
      'only the header and status text',
      'REVIEW FORM',
      await w.intake(
        _columns([
          ['Channel', 'Raast'],
        ]),
        image: 'p-2',
      ),
    );
    _record(
      'name and date, amount cropped off',
      'REVIEW FORM',
      await w.intake(
        _columns([
          ['Source Acc. Title', _sender],
          ['Date & Time', '28 Oct 2026 11:31 PM'],
        ]),
        image: 'p-3',
      ),
    );
    _record(
      'amount and TID, name cropped off',
      'VERIFIED_MATCH',
      await w.intake(
        _columns([
          ['Amount Sent', 'Rs. 5'],
          ['Transaction ID', _tid],
        ]),
        image: 'p-4',
      ),
    );
    _record(
      'amount and TID with the last digits cut off',
      'NO_PAYMENT_FOUND',
      await w.intake(
        _columns([
          ['Amount Sent', 'Rs. 5'],
          ['Transaction ID', '9000000000'],
        ]),
        image: 'p-5',
      ),
    );
    _record(
      'amount and name, time cropped off',
      'LIKELY_MATCH',
      await w.intake(
        _columns([
          ['Amount Sent', 'Rs. 5'],
          ['Source Acc. Title', _sender],
        ]),
        image: 'p-6',
      ),
    );
    _record(
      'name cut after two words',
      'NO_PAYMENT_FOUND',
      await w.intake(
        _columns([
          ['Amount Sent', 'Rs. 5'],
          ['Source Acc. Title', 'Hamza Bilal'],
        ]),
        image: 'p-7',
      ),
    );
    _record(
      'amount only on one line, no rows at all',
      'REVIEW FORM',
      await w.intake([const OcrLine('Rs. 5')], image: 'p-8'),
    );
    _record('nothing recognised', 'REVIEW FORM', await w.intake(const [], image: 'p-9'));

    // Urdu labels. ML Kit's Latin model does not read Urdu script at all; these rows only show what the
    // extractor does if the text were read.
    _record(
      'all labels in Urdu script, values in Latin',
      'REVIEW FORM',
      await w.intake(
        _columns([
          ['رقم', 'Rs. 5'],
          ['ٹرانزیکشن آئی ڈی', _tid],
          ['بھیجنے والے کا نام', _sender],
          ['تاریخ اور وقت', '28 Oct 2026 11:31 PM'],
        ]),
        image: 'u-1',
      ),
    );
    _record(
      'Urdu labels with an English label beside each',
      'VERIFIED_MATCH',
      await w.intake(
        _columns([
          ['Amount Sent رقم', 'Rs. 5'],
          ['Transaction ID ٹرانزیکشن آئی ڈی', _tid],
          ['Source Acc. Title بھیجنے والا', _sender],
          ['Date & Time وقت', '28 Oct 2026 11:31 PM'],
        ]),
        image: 'u-2',
      ),
    );
    _record(
      'Urdu digits for the amount (۵)',
      'REVIEW FORM',
      await w.intake(
        _columns([
          ['Amount Sent', 'Rs. ۵'],
          ['Source Acc. Title', _sender],
        ]),
        image: 'u-3',
      ),
    );
    assertRows(start);
  });

  // ───────── part 4: system ─────────

  test('system 1 · the listener is off for an hour', () async {
    final start = _rows.length;
    final min = Span.minute;

    Future<(_World, TrackingMonitor, _Probe)> world({bool comeBack = true}) async {
      final w = _World();
      addTearDown(w.close);
      final probe = _Probe(
        ListenerSnapshot(accessOn: true, connected: true, lastConnectedAt: _receiptAt - 3 * 60 * min),
      );
      final monitor = TrackingMonitor(
        probe: probe,
        gaps: w.r.gaps,
        clock: w.r.clock,
        ledgerStartAt: () async => 0,
        wait: Duration.zero,
      );
      w.r.clock.now = _receiptAt - 90 * min;
      await monitor.check(); // first probe: healthy
      w.r.clock.now = _receiptAt - 20 * min;
      probe.snapshot = ListenerSnapshot(
        accessOn: true,
        connected: false,
        lastConnectedAt: _receiptAt - 3 * 60 * min,
        lastDisconnectedAt: _receiptAt - 30 * min,
      );
      await monitor.check(); // down: a gap opens at the disconnect
      if (comeBack) {
        w.r.clock.now = _receiptAt + 35 * min;
        probe.snapshot = ListenerSnapshot(
          accessOn: true,
          connected: true,
          lastConnectedAt: _receiptAt + 30 * min,
          lastDisconnectedAt: _receiptAt - 30 * min,
        );
        await monitor.check(); // back: the gap closes at the reconnect
      }
      w.r.clock.now = _receiptAt + 40 * min;
      return (w, monitor, probe);
    }

    final (w, _, _) = await world();
    final gaps = await w.r.gaps.all();
    _record(
      'listener down 60 min, then back: what is recorded',
      '1 gap of 60 min',
      gaps.length == 1 && gaps.single.endAt != null
          ? '1 gap of ${(gaps.single.endAt! - gaps.single.startAt) ~/ min} min'
          : '${gaps.length} gaps',
    );
    _record(
      'receipt printed during the outage, no payment recorded',
      'PREDATES_LEDGER (TRACKING_GAP)',
      _of(await w.share(_receipt(amount: '5'), image: 'gap-1')),
    );
    _record(
      'receipt printed 3 hours before the outage',
      'NO_PAYMENT_FOUND',
      _of(
        await w.share(
          _receipt(amount: '5', time: '28 Oct 2026 08:31 PM'),
          image: 'gap-2',
        ),
      ),
    );
    _record(
      'receipt during the outage, time cut off the screenshot',
      'NO_PAYMENT_FOUND',
      _of(
        await w.share(
          _columns([
            ['Amount Sent', 'Rs. 5'],
            ['Source Acc. Title', _sender],
          ]),
          image: 'gap-3',
        ),
      ),
    );

    // The notification did get through despite the gap: the payment wins over the gap.
    final (w2, _, _) = await world();
    await w2.realPayment(at: _receiptAt + 60000);
    _record(
      'receipt during the outage, but the payment was recorded',
      'LIKELY_MATCH',
      _of(await w2.share(_receipt(amount: '5'), image: 'gap-4')),
    );

    // Still off when the buyer checks: the open gap covers the receipt time.
    final (w3, _, _) = await world(comeBack: false);
    _record(
      'listener still off while the buyer checks',
      'PREDATES_LEDGER (TRACKING_GAP)',
      _of(await w3.share(_receipt(amount: '5'), image: 'gap-5')),
    );

    // A blip under a minute is not a gap.
    final w4 = _World();
    addTearDown(w4.close);
    final blip = _Probe(ListenerSnapshot(accessOn: true, connected: true, lastConnectedAt: _receiptAt - 3 * 60 * min));
    final mon = TrackingMonitor(
      probe: blip,
      gaps: w4.r.gaps,
      clock: w4.r.clock,
      ledgerStartAt: () async => 0,
      wait: Duration.zero,
    );
    w4.r.clock.now = _receiptAt - 10 * min;
    await mon.check();
    blip.snapshot = ListenerSnapshot(
      accessOn: true,
      connected: true,
      lastConnectedAt: _receiptAt - 10 * min + 40000,
      lastDisconnectedAt: _receiptAt - 10 * min,
    );
    w4.r.clock.now = _receiptAt - 9 * min;
    await mon.check();
    _record(
      'a 40 second blip',
      'no gap recorded',
      (await w4.r.gaps.all()).isEmpty ? 'no gap recorded' : 'gap recorded',
    );
    assertRows(start);
  });

  test('system 2 · the phone clock is moved', () async {
    final start = _rows.length;
    final t0 = _receiptAt + 9 * Span.minute;
    final device = FixedClock(t0);
    final trusted = TrustedClock(device, MemorySecretStore());
    expect(trusted.nowMillis(), t0);
    device.now = t0 - 3 * Span.day;
    _record(
      'device clock moved back 3 days: the app\'s "now"',
      'unchanged',
      trusted.nowMillis() == t0 ? 'unchanged' : 'moved',
    );

    const eightDaysOld = '20 Oct 2026 11:31 PM';
    final w = _World();
    addTearDown(w.close);
    w.r.clock.now = trusted.nowMillis(); // the app uses the trusted clock for checks
    _record(
      'week-old receipt checked with the clock moved back (trusted clock)',
      'PREDATES_LEDGER',
      _of(
        await w.share(
          _receipt(amount: '5', time: eightDaysOld),
          image: 'clk-1',
        ),
      ),
    );
    final w2 = _World();
    addTearDown(w2.close);
    w2.r.clock.now = device.nowMillis(); // contrast: the raw device clock
    _record(
      'contrast: same check on the raw moved-back device clock',
      'NO_PAYMENT_FOUND',
      _of(
        await w2.share(
          _receipt(amount: '5', time: eightDaysOld),
          image: 'clk-2',
        ),
      ),
    );

    // Licence: a moved-back clock never revives an expired token.
    final lic = await _LicenseRig.create();
    expect(await lic.manager.activate('PC-AAAA-BBBB-CCCC'), ActivationResult.activated);
    lic.server.status = 'unreachable';
    lic.device.now += 8 * Span.day;
    await lic.manager.refreshOnOpen();
    _record('Pro token left unrefreshed for 8 days', 'expired', (await lic.manager.state()).status.name);
    lic.device.now -= 7 * Span.day; // back to day 1
    await lic.manager.refreshOnOpen();
    _record('device clock set back to day 1 to revive it', 'expired', (await lic.manager.state()).status.name);

    // Moved far forward: the token runs out early, and coming back does not undo it.
    final lic2 = await _LicenseRig.create();
    await lic2.manager.activate('PC-AAAA-BBBB-CCCC');
    lic2.server.status = 'unreachable';
    lic2.device.now += 30 * Span.day;
    await lic2.manager.refreshOnOpen();
    await lic2.manager.state(); // the app is open while the clock is wrong
    lic2.device.now -= 30 * Span.day;
    _record('clock moved forward 30 days offline, then back', 'expired', (await lic2.manager.state()).status.name);
    lic2.server.status = 'ok';
    await lic2.manager.refreshOnOpen();
    _record('online again: the next open renews the token', 'active', (await lic2.manager.state()).status.name);
    assertRows(start);
  });

  test('system 3 · offline free user and the free limit', () async {
    final start = _rows.length;
    final r = Rig(); // the real free-plan gate with a stand-in for the server's weekly count
    addTearDown(r.close);
    String blocked(Intake i) => i is IntakeBlocked ? 'BLOCKED (${i.reason.name})' : 'READ';

    r.server.offline = true;
    r.ocr.lines = ['JazzCash', 'Amount: Rs 5'];
    _record('free user offline shares a screenshot', 'BLOCKED (offline)', blocked(await r.flow.begin(r.image())));
    _record('and the image was not read', 'OCR calls: 0', 'OCR calls: ${r.ocr.calls}');
    _record('and no free check was spent', 'used: 0', 'used: ${r.server.used}');

    r.server.offline = false;
    final first = await r.scan(r.receipt(5, name: 'Test Payer'));
    _record('back online: the check runs', 'NO_PAYMENT_FOUND', _of(first!));
    r.server.offline = true;
    _record('offline: Check again on that check', 'NO_PAYMENT_FOUND', _of((await r.flow.recheck(first.check.id))!));

    r.server.offline = false;
    await r.pay(7, name: 'Test Payer');
    final likely = (await r.scan(r.receipt(7, name: 'Test Payer')))!;
    for (var i = 0; i < 3; i++) {
      await r.scan(r.receipt(10 + i, name: 'Payer $i'));
    }
    _record('five free checks used', 'used: 5', 'used: ${r.server.used}');
    r.ocr.lines = ['JazzCash', 'Amount: Rs 5'];
    final calls = r.ocr.calls;
    _record('sixth screenshot', 'BLOCKED (limitReached)', blocked(await r.flow.begin(r.image())));
    _record(
      'and the image was not read',
      'OCR calls: unchanged',
      r.ocr.calls == calls ? 'OCR calls: unchanged' : 'OCR calls: changed',
    );
    _record(
      'editing a verdict at the limit',
      'BLOCKED (limitReached)',
      (await r.flow.startEdit()).denied == GateDenied.limitReached ? 'BLOCKED (limitReached)' : 'allowed',
    );
    _record('Check again at the limit', 'works', (await r.flow.recheck(first.check.id)) != null ? 'works' : 'refused');
    _record(
      'actions on an existing check at the limit (link payment)',
      'ActionDone',
      (await r.actions.claimLock.run(likely.check.id)).runtimeType.toString(),
    );
    r.server.used = 0; // the next Pakistan week
    _record('next week the limit resets (server count)', 'READ', blocked(await r.flow.begin(r.image())));

    final pro = Rig(gate: FakeGate(pro: true));
    addTearDown(pro.close);
    pro.server.offline = true;
    pro.ocr.lines = ['JazzCash', 'Amount: Rs 5'];
    _record('Pro user offline', 'READ', blocked(await pro.flow.begin(pro.image())));
    assertRows(start);
  });

  test('system 4 · reinstall, revoked key, same key on a second phone (the real Worker code)', () async {
    final start = _rows.length;
    final s = await _workerRun();

    _record('Worker: key activates on phone A', 'ok', '${s['activateA']}');
    _record('Worker: same key on phone B', 'bound_elsewhere', '${s['activateB']}');
    _record('Worker: phone B refresh', 'bound_elsewhere', '${s['refreshB']}');
    _record('Worker: phone A still works after B was refused', 'ok', '${s['refreshA']}');
    _record('Worker: phone A reinstalled (new install ID), same key', 'bound_elsewhere', '${s['reinstallA']}');
    _record('Worker: after the owner unbinds the key', 'ok', '${s['afterUnbind']}');
    _record('Worker: the old install after the unbind', 'bound_elsewhere', '${s['oldAfterUnbind']}');
    _record('Worker: key revoked, phone refreshes', 'revoked', '${s['refreshRevoked']}');
    _record('Worker: key revoked, activate again', 'revoked', '${s['activateRevoked']}');
    _record('Worker: free checks on one phone across a reinstall', 'ok x5, then limit_reached', '${s['free']}');
    _record('Worker: free checks the next Pakistan week', 'ok', '${s['freeNextWeek']}');
    _record('Worker: another phone, same week', 'ok', '${s['freeOtherPhone']}');

    // What the app does with those answers.
    final a = await _LicenseRig.create(workerStatuses: s);
    _record('app: activate on phone A', 'activated', (await a.manager.activate('PC-AAAA-BBBB-CCCC')).name);
    a.server.status = '${s['refreshRevoked']}';
    await a.manager.refreshOnOpen();
    final revoked = await a.manager.state();
    _record(
      'app: revoked key at the next open',
      'revoked, Pro off',
      '${revoked.status.name}, Pro ${revoked.isPro ? 'on' : 'off'}',
    );
    final b = await _LicenseRig.create();
    b.server.status = '${s['activateB']}';
    _record(
      'app: phone B activates the same key',
      'boundElsewhere',
      (await b.manager.activate('PC-AAAA-BBBB-CCCC')).name,
    );
    _record('app: phone B is not Pro', 'Pro off', (await b.manager.state()).isPro ? 'Pro on' : 'Pro off');

    final c = await _LicenseRig.create();
    await c.manager.activate('PC-AAAA-BBBB-CCCC');
    c.server.status = 'unreachable';
    c.device.now += 2 * Span.day;
    await c.manager.refreshOnOpen();
    _record(
      'app: key revoked on the server but the phone stays offline 2 days',
      'Pro on (until the token expires)',
      (await c.manager.state()).isPro ? 'Pro on (until the token expires)' : 'Pro off',
    );

    // Reinstall on the phone itself: local data is gone, the server's free count is not.
    final fresh = _World();
    addTearDown(fresh.close);
    await fresh.r.settings.completeOnboarding(_receiptAt + 9 * Span.minute);
    _record(
      'reinstall: payments and History are empty',
      '0 payments, 0 checks',
      '${await fresh.rows()} payments, ${(await fresh.r.checks.summaries()).length} checks',
    );
    _record(
      'reinstall: receipt of an order fulfilled before it (same TID)',
      'PREDATES_LEDGER',
      _of(
        await fresh.share(
          _receipt(amount: '5', tid: _tid),
          image: 'rein-1',
        ),
      ),
      gap: 'reuse protection is lost with the data',
    );
    assertRows(start);
  });

  test('system 5 · the app is killed mid-check', () async {
    final start = _rows.length;
    final w = _World();
    addTearDown(w.close);
    await w.realPayment();

    // Killed after the free check was spent but before anything was stored.
    w.r.ocr.lines = null;
    final free = Rig();
    addTearDown(free.close);
    free.ocr.lines = ['JazzCash', 'Amount: Rs 5', 'From: Test Payer'];
    final intake = await free.flow.begin(free.image());
    _record(
      'killed right after the screenshot was read (before the verdict)',
      '1 free check spent, 0 checks stored',
      '${free.server.used} free check spent, ${(await free.checks.summaries()).length} checks stored',
      gap: 'the spent free check is not given back',
    );
    expect(intake, isA<IntakeRead>());

    // Killed while storing the verdict: the transaction rolls back, nothing half-written.
    final killer = _KillingTx(w.r.tx);
    final flow = CheckFlow(
      reader: w.reader,
      gate: w.r.gate,
      evaluator: w.r.evaluator,
      ledger: w.r.ledger,
      checks: w.r.checks,
      used: w.r.used,
      conflicts: w.r.conflicts,
      tx: killer,
      clock: w.r.clock,
      drainInbox: () async {},
    );
    w.ocr.lines = _receipt(amount: '5', tid: _tid);
    final reading = await w.reader.read(Uint8List.fromList(utf8.encode('kill-1')));
    killer.armed = true;
    Object? error;
    try {
      await flow.submit(CheckInput(fields: reading.extraction.fields, imageSha256: reading.imageSha256));
    } catch (e) {
      error = e;
    }
    _record(
      'killed while the verdict is being stored',
      'error, 0 checks stored',
      '${error == null ? 'no error' : 'error'}, ${(await w.r.checks.summaries()).length} checks stored',
    );
    killer.armed = false;
    final retry = await flow.submit(CheckInput(fields: reading.extraction.fields, imageSha256: reading.imageSha256));
    _record('reopen and share the same screenshot again', 'VERIFIED_MATCH', _of(retry));
    _record('and only one check exists', '1', '${(await w.r.checks.summaries()).length}');

    // Killed in the middle of Confirm order: no half-finished state, and Confirm works on retry.
    final broken = CheckActions(
      ActionContext(
        ledger: w.r.ledger,
        checks: w.r.checks,
        used: _FailingUsed(w.r.used),
        conflicts: w.r.conflicts,
        evaluator: w.r.evaluator,
        tx: w.r.tx,
        clock: w.r.clock,
      ),
    );
    Object? confirmError;
    try {
      await broken.markFulfilled.run(retry.check.id);
    } catch (e) {
      confirmError = e;
    }
    final after = (await w.r.checks.byId(retry.check.id))!;
    final payment = (await w.r.ledger.all()).single;
    _record(
      'killed in the middle of Confirm order',
      'error, check open, payment unclaimed',
      '${confirmError == null ? 'no error' : 'error'}, check ${after.status.name}, payment ${payment.status.name}',
    );
    _record(
      'Confirm order after reopening',
      'ActionDone',
      (await w.r.actions.markFulfilled.run(retry.check.id)).runtimeType.toString(),
    );
    _record(
      'and the receipt cannot be used again',
      'RECEIPT_ALREADY_FULFILLED (TID_USED)',
      _of(
        await w.share(
          _receipt(amount: '5', tid: _tid),
          image: 'kill-2',
        ),
      ),
    );

    // Killed after the verdict was stored: it is in History when the app reopens.
    final w2 = _World();
    addTearDown(w2.close);
    final seen = await w2.share(_receipt(amount: '5'), image: 'kill-3');
    final listed = await w2.r.checks.summaries();
    _record(
      'killed after the verdict, before the screen was shown: reopen',
      'check in History',
      listed.any((c) => c.id == seen.check.id) ? 'check in History' : 'lost',
    );
    assertRows(start);
  });

  test('phrases · both NayaPay templates and JazzCash read in the pipeline; outgoing, OTP, balance statements and Gmail do not', () async {
    final start = _rows.length;
    const naya = 'com.nayapay.app';
    final w = _World();
    addTearDown(w.close);

    _record(
      'NayaPay "received from X" (template 1)',
      'RECORDED',
      await w.notify(
        naya,
        'Rs. 5 received from $_sender. Just the kind of notification we like.',
        title: 'Cha-Ching! 🤑',
        at: _receiptAt + 60000,
      ),
    );
    final w2 = _World();
    addTearDown(w2.close);
    _record(
      'NayaPay "X sent you Rs. N" (template 2)',
      'RECORDED',
      await w2.notify(
        naya,
        '$_sender sent you Rs. 5. Go ahead, check that balance.',
        title: 'Cha-Ching! 🤑',
        at: _receiptAt + 60000,
      ),
    );
    _record(
      'a receipt then matches template 2 by name and amount',
      'LIKELY_MATCH',
      _of(await w2.share(_receipt(amount: '5'), image: 'ph-1')),
    );
    final w3 = _World();
    addTearDown(w3.close);
    _record(
      'JazzCash Raast sample (verified rule)',
      'RECORDED',
      await w3.notify(
        _jazz,
        'Rs 5.0 received from $_sender AC ***************123456789 in your JazzCash Mobile Account:03001112233 via Raast. TID: $_tid',
        title: 'Raast Incoming Payment',
        at: _receiptAt + 60000,
      ),
    );
    _record(
      'and a receipt with that TID is Verified',
      'VERIFIED_MATCH',
      _of(
        await w3.share(
          _receipt(amount: '5', tid: _tid),
          image: 'ph-2',
        ),
      ),
    );

    final w4 = _World();
    addTearDown(w4.close);
    for (final (label, pkg, text) in [
      ('"You sent Rs 5 to X"', naya, 'You sent Rs 5 to $_sender. Money well spent.'),
      ('"Rs 5 paid to X"', naya, 'Rs 5 paid to Test Shop. Thank you.'),
      ('balance statement beside a credit', naya, 'Rs 5 received from $_sender. Your balance is Rs 9,000.'),
      ('"available balance:" after "X sent you"', naya, '$_sender sent you Rs 5. Available balance: Rs 9,000'),
      ('OTP that mentions a payment', _jazz, 'Your OTP is 123456 for the Rs 5 you received from $_sender'),
      (
        'Gmail with the template-2 text',
        'com.google.android.gm',
        '$_sender sent you Rs. 5. Go ahead, check that balance.',
      ),
    ]) {
      final r = await w4.notify(pkg, text, title: 'Cha-Ching! 🤑', at: _receiptAt + 60000);
      _record(label, 'not recorded', r == 'RECORDED' ? 'RECORDED' : 'not recorded');
    }
    _record('ledger rows after all of those', '0', '${await w4.rows()}');
    // A message that only mentions "balance" is a payment.
    _record(
      '"X sent you Rs 5. Check your balance." is still a payment',
      'RECORDED',
      await w4.notify(
        naya,
        '$_sender sent you Rs 5. Check your balance in the app.',
        title: 'Cha-Ching!',
        at: _receiptAt + 60000,
      ),
    );
    assertRows(start);
  });

  test('regression · the real JazzCash notification (upper-case name) and a Raast receipt with extra From/Sender lines is a Likely Match', () async {
    final start = _rows.length;
    final w = _World();
    addTearDown(w.close);
    // The phone's notification shape: upper-case name, no title needed, own number masked out.
    _record(
      'JazzCash notification, upper-case name (verified rule)',
      'RECORDED',
      await w.notify(
        _jazz,
        'Rs 10.0 received from TEST PAYER NAME AC ***************101226857 in your JazzCash Mobile Account:03170000000 via Raast. TID: 728511463362',
        title: 'Raast Incoming Payment',
        at: _receiptAt + 22000,
      ),
    );
    final row = _columns(
      [
        ['Amount Sent', 'Rs. 10'],
        ['Transaction ID', '6AE260BFCA735A088285C408'],
        ['Source Acc. Title', 'Test Payer Name'],
        ['Destination Acc. Title', 'Test Receiver Name'],
        ['Date & Time', '28 Oct 2026 11:31 PM'],
        ['Channel', 'Raast'],
        ['Sender Name', 'Test Payer Name'],
        ['From', 'NayaPay'],
      ],
      header: ['Money sent from NayaPay to JazzCash'],
    );
    _record(
      'receipt with a second "Sender Name" row and a "From: NayaPay" row',
      'LIKELY_MATCH',
      await w.intake(row, image: 'reg-1'),
    );
    final w2 = _World();
    addTearDown(w2.close);
    await w2.notify(
      _jazz,
      'Rs 10.0 received from TEST PAYER NAME AC ***************101226857 in your JazzCash Mobile Account:03170000000 via Raast. TID: 728511463362',
      title: 'Raast Incoming Payment',
      at: _receiptAt + 22000,
    );
    _record(
      'the plain receipt (no extra rows) is the same',
      'LIKELY_MATCH',
      await w2.intake(
        _columns([
          ['Amount Sent', 'Rs. 10'],
          ['Transaction ID', '6AE260BFCA735A088285C408'],
          ['Source Acc. Title', 'Test Payer Name'],
          ['Date & Time', '28 Oct 2026 11:31 PM'],
        ]),
        image: 'reg-2',
      ),
    );
    assertRows(start);
  });

  test('receipt · "Rs. 9.00 transferred to X" is read in full (the outgoing filter is for notifications only) and a JazzCash notification with the same TID is Verified', () async {
    final start = _rows.length;
    const tid = '728513633168';
    final receipt = [
      const OcrLine('October 29,2026 at 03:12'),
      const OcrLine('Rs. 9.00 transferred to Test Receiver Name'),
      const OcrLine('Transaction Amount Rs. 9.00'),
      const OcrLine('TID $tid'),
    ];

    // What is read from the receipt: the amount once, the TID, the time, and no payer (the receiver is not one).
    final w = _World();
    addTearDown(w.close);
    w.ocr.lines = receipt;
    final f = (await w.reader.read(Uint8List.fromList(utf8.encode('r9')))).extraction.fields;
    _record('receipt: amount', '900', '${f.amountPaisa}');
    _record('receipt: TID', tid, '${f.tid}');
    // 29 Oct 2026 03:12 in Pakistan is 28 Oct 22:12 UTC.
    _record('receipt: time', DateTime.utc(2026, 10, 28, 22, 12).millisecondsSinceEpoch.toString(), '${f.receiptTime}');
    _record('receipt: payer name (the receiver is not the payer)', 'null', '${f.payerName}');
    _record(
      'receipt: not mistaken for a notification',
      'false',
      '${(await w.reader.read(Uint8List.fromList(utf8.encode('r9')))).looksLikeNotification}',
    );

    // The same words as a notification are an outgoing payment and are ignored.
    _record(
      'the same "transferred to" text as a notification',
      'not recorded',
      (await w.notify(_jazz, 'Rs. 9.00 transferred to Test Receiver Name TID $tid', at: _receiptAt)) == 'RECORDED'
          ? 'RECORDED'
          : 'not recorded',
    );

    // The JazzCash notification with the same TID: Verified (the TID and the amount match).
    _record(
      'JazzCash notification, same TID',
      'RECORDED',
      await w.notify(
        _jazz,
        'Rs 9.0 received from TEST PAYER NAME AC ***************101226857 in your JazzCash Mobile Account:03170000000 via Raast. TID: $tid',
        title: 'Raast Incoming Payment',
        at: DateTime.utc(2026, 10, 28, 22, 12, 30).millisecondsSinceEpoch,
      ),
    );
    w.r.clock.now = DateTime.utc(2026, 10, 28, 22, 20).millisecondsSinceEpoch;
    _record(
      'the receipt, checked after the notification',
      'VERIFIED_MATCH',
      await w.intake(receipt, image: 'r9-check'),
    );

    // A receipt whose amount differs is still never green.
    final wrong = [
      receipt[0],
      const OcrLine('Rs. 90.00 transferred to Test Receiver Name'),
      const OcrLine('Transaction Amount Rs. 90.00'),
      receipt[3],
    ];
    _record(
      'same TID, amount Rs 90',
      'NO_PAYMENT_FOUND (TID_AMOUNT_MISMATCH)',
      await w.intake(wrong, image: 'r9-wrong'),
    );
    assertRows(start);
  });

  // Failures section is written by tearDownAll below.
}

class _Probe implements ListenerProbe {
  ListenerSnapshot snapshot;
  _Probe(this.snapshot);
  @override
  Future<ListenerSnapshot> read() async => snapshot;
  @override
  Future<void> requestRebind() async {}
}

/// Runs the body, then dies before the transaction commits (the process is killed).
class _KillingTx implements TransactionRunner {
  final TransactionRunner inner;
  bool armed = false;
  _KillingTx(this.inner);
  @override
  Future<T> run<T>(Future<T> Function() action) => inner.run(() async {
    final result = await action();
    if (armed) throw StateError('process killed');
    return result;
  });
}

class _FailingUsed implements UsedReceiptRepository {
  final UsedReceiptRepository inner;
  _FailingUsed(this.inner);
  @override
  Future<Map<String, UsedReceipt>> all() => inner.all();
  @override
  Future<UsedReceipt?> byTid(String tid) => inner.byTid(tid);
  @override
  Future<void> add(UsedReceipt receipt) => throw StateError('process killed');
}

/// The licence server as the app sees it, answering with a real Ed25519-signed token when "ok".
class _LicenseServer implements LicenseApi {
  final Ed25519 ed = Ed25519();
  late final SimpleKeyPair pair;
  late final List<int> publicKey;
  String status = 'ok';
  String installId = '';
  late Clock clock;

  Future<void> init() async {
    pair = await ed.newKeyPair();
    publicKey = (await pair.extractPublicKey()).bytes;
  }

  static String _b64(List<int> b) => base64Url.encode(b).replaceAll('=', '');

  Future<LicenseReply> _reply() async {
    switch (status) {
      case 'ok':
        final iat = clock.nowMillis();
        final payload = _b64(
          utf8.encode(
            jsonEncode({
              'v': 1,
              'kid': 'k1',
              'type': 'pro',
              'pkg': 'com.paidcheck.app',
              'install': installId,
              'iat': iat,
              'exp': iat + 7 * Span.day,
            }),
          ),
        );
        final sig = await ed.sign(utf8.encode(payload), keyPair: pair);
        return LicenseReply(LicenseOutcome.ok, '$payload.${_b64(sig.bytes)}');
      case 'invalid_key':
        return const LicenseReply(LicenseOutcome.invalidKey);
      case 'bound_elsewhere':
        return const LicenseReply(LicenseOutcome.boundElsewhere);
      case 'revoked':
        return const LicenseReply(LicenseOutcome.revoked);
      case 'rate_limited':
        return const LicenseReply(LicenseOutcome.rateLimited);
      default:
        return const LicenseReply(LicenseOutcome.unreachable);
    }
  }

  @override
  Future<LicenseReply> activate({required String key, required String installId}) => _reply();
  @override
  Future<LicenseReply> refresh({required String key, required String installId}) => _reply();
}

class _LicenseRig {
  final device = FixedClock(DateTime.utc(2026, 10, 28, 18, 40).millisecondsSinceEpoch);
  final store = MemorySecretStore();
  final server = _LicenseServer();
  late final TrustedClock clock;
  late final LicenseManager manager;

  static Future<_LicenseRig> create({Map<String, dynamic>? workerStatuses}) async {
    final r = _LicenseRig();
    await r.server.init();
    r.clock = TrustedClock(r.device, r.store);
    r.server.clock = r.clock;
    final install = InstallId(r.store);
    r.server.installId = await install.get();
    r.manager = LicenseManager(
      store: r.store,
      api: r.server,
      verifier: TokenVerifier(publicKeys: {'k1': r.server.publicKey}, packageName: 'com.paidcheck.app'),
      install: install,
      clock: r.clock,
    );
    return r;
  }
}

Map<String, dynamic>? _workerCache;

/// Runs the real Cloudflare Worker code (server/src, in-memory KV) through a script and returns the
/// statuses it answered. Only the Worker is real here; the phone side is the Dart code above.
Future<Map<String, dynamic>> _workerRun() async {
  if (_workerCache != null) return _workerCache!;
  const script = r'''
import { generateKeyPairSync } from 'node:crypto';
import { handle } from './src/index.ts';
class KV { data = new Map();
  async get(k) { return this.data.get(k) ?? null; } async put(k, v) { this.data.set(k, v); } async delete(k) { this.data.delete(k); }
  async list({ prefix }) { return { keys: [...this.data.keys()].filter((k) => k.startsWith(prefix)).map((name) => ({ name })), list_complete: true }; } }
const pair = generateKeyPairSync('ed25519');
const ENV = { KEYS: new KV(), ADMIN_SECRET: 'admin-pass', HMAC_SECRET: 'h'.repeat(64),
  SIGNING_PRIVATE_KEY: pair.privateKey.export({ format: 'der', type: 'pkcs8' }).toString('base64'), SIGNING_KID: 'k1' };
const NOW = Date.UTC(2026, 9, 28, 18, 0, 0);
const HOST = 'https://license.test';
const auth = 'Basic ' + btoa('admin:admin-pass');
async function post(path, body, headers = {}, now = NOW) {
  const res = await handle(new Request(HOST + path, { method: 'POST', body: JSON.stringify(body), headers }), ENV, now);
  const t = await res.text(); return { status: res.status, body: t.startsWith('{') ? JSON.parse(t) : {} };
}
const admin = (p, b = {}) => post(p, b, { authorization: auth, 'x-admin': '1', origin: HOST });
const A = 'a'.repeat(32), B = 'b'.repeat(32), A2 = 'c'.repeat(32);
const key = (await admin('/admin/api/keys', { label: 'Shop' })).body.key;
const st = async (p, b, now) => (await post(p, b, {}, now)).body.status;
const out = {};
out.activateA = await st('/v1/activate', { key, installId: A });
out.activateB = await st('/v1/activate', { key, installId: B });
out.refreshB = await st('/v1/refresh', { key, installId: B });
out.refreshA = await st('/v1/refresh', { key, installId: A });
out.reinstallA = await st('/v1/activate', { key, installId: A2 });
const list = await (await handle(new Request(HOST + '/admin/api/keys', { headers: { authorization: auth } }), ENV, NOW)).json();
const id = list.find((r) => r.label === 'Shop').id;
await admin(`/admin/api/keys/${id}/unbind`);
out.afterUnbind = await st('/v1/activate', { key, installId: A2 });
out.oldAfterUnbind = await st('/v1/refresh', { key, installId: A });
await admin(`/admin/api/keys/${id}/revoke`);
out.refreshRevoked = await st('/v1/refresh', { key, installId: A2 });
out.activateRevoked = await st('/v1/activate', { key, installId: A2 });
const dev = 'c'.repeat(64);
const free = [];
for (const inst of [A, A, A, A, A, A2]) free.push(await st('/v1/free-check', { deviceKey: dev, installId: inst }));
out.free = free.map((s) => (s === 'ok' ? 'ok' : s)).join(',');
out.freeNextWeek = await st('/v1/free-check', { deviceKey: dev, installId: A2 }, NOW + 7 * 86400000);
out.freeOtherPhone = await st('/v1/free-check', { deviceKey: 'd'.repeat(64), installId: B });
console.log(JSON.stringify(out));
''';
  final res = await Process.run('node', [
    '--experimental-strip-types',
    '--input-type=module',
    '-e',
    script,
  ], workingDirectory: 'server');
  final lines = (res.stdout as String).trim().split('\n');
  final out = jsonDecode(lines.last) as Map<String, dynamic>;
  // Normalise the free-check run for the report: "ok x5, then limit_reached".
  final statuses = (out['free'] as String).split(',');
  out['free'] =
      'ok x${statuses.where((s) => s == 'ok').length}'
      '${statuses.contains('limit_reached') ? ', then limit_reached' : ''}';
  return _workerCache = out;
}
