import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/actions/action_result.dart';
import 'package:paidcheck/bridge/host_port.dart';
import 'package:paidcheck/check/check_flow.dart';
import 'package:paidcheck/core/models/models.dart';
import 'package:paidcheck/ui/kit/tokens.dart';
import 'package:paidcheck/ui/kit/verdict_style.dart';
import 'package:paidcheck/ui/verdict/verdict_data_builder.dart';
import 'package:paidcheck/ui/verdict/resend_request.dart';
import 'package:paidcheck/ui/verdict/verdict_screen.dart';
import 'package:paidcheck/ui/view_models.dart';

import 'check/check_rig.dart';

class _Security implements ScreenSecurity {
  @override
  Future<void> setSecure(bool on) async {}
}

const _min = 60 * 1000;

/// A receipt that shows an amount and a time, but no sender.
ReceiptFields _unnamed({int amount = 1000, required int time, String? name}) =>
    ReceiptFields(amountPaisa: amount, receiptTime: time, payerName: name);

Future<CheckOutcome> _submit(Rig r, ReceiptFields f, String image) =>
    r.flow.submit(CheckInput(fields: f, imageSha256: image));

String _of(CheckOutcome o) =>
    o.check.verdict.code + (o.check.verdictReason == null ? '' : ' (${o.check.verdictReason!.code})');

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('1 · a receipt with no sender name and exactly one unclaimed payment of that amount within 10 minutes is a manual check, never green or blue', () async {
    final r = Rig(gate: FakeGate());
    addTearDown(r.close);
    r.clock.now = at(15, 0);
    final t = at(14, 30);
    final id = await r.pay(10, name: 'Rawal Abbas', receivedAt: t + 3 * _min);

    final o = await _submit(r, _unnamed(time: t), 'a');
    expect(_of(o), 'NO_PAYMENT_FOUND (SENDER_NAME_MISSING)');
    expect(o.check.matchedPaymentId, id);
    expect(o.check.verdict.isGreen, isFalse);
    expect(o.check.verdict, isNot(VerdictCode.likelyMatch));
    expect(o.check.status, CheckStatus.open);

    // The window is 10 minutes either way, inclusive.
    final edge = Rig(gate: FakeGate());
    addTearDown(edge.close);
    edge.clock.now = at(15, 0);
    await edge.pay(10, name: 'Rawal Abbas', receivedAt: t + 10 * _min);
    expect(_of(await _submit(edge, _unnamed(time: t), 'a')), 'NO_PAYMENT_FOUND (SENDER_NAME_MISSING)');
    final past = Rig(gate: FakeGate());
    addTearDown(past.close);
    past.clock.now = at(15, 0);
    await past.pay(10, name: 'Rawal Abbas', receivedAt: t + 10 * _min + 1);
    expect(_of(await _submit(past, _unnamed(time: t), 'a')), 'NO_PAYMENT_FOUND');
    final early = Rig(gate: FakeGate());
    addTearDown(early.close);
    early.clock.now = at(15, 0);
    await early.pay(10, name: 'Rawal Abbas', receivedAt: t - 10 * _min);
    expect(
      _of(await _submit(early, _unnamed(time: t), 'a')),
      'NO_PAYMENT_FOUND (SENDER_NAME_MISSING)',
      reason: 'payment 10 min before the printed time',
    );

    // Zero or several fits keep the plain verdict.
    final none = Rig(gate: FakeGate());
    addTearDown(none.close);
    none.clock.now = at(15, 0);
    await none.pay(25, name: 'Rawal Abbas', receivedAt: t); // another amount
    expect(_of(await _submit(none, _unnamed(time: t), 'a')), 'NO_PAYMENT_FOUND');
    final two = Rig(gate: FakeGate());
    addTearDown(two.close);
    two.clock.now = at(15, 0);
    await two.pay(10, name: 'Rawal Abbas', tid: 'T1AAAA', receivedAt: t + _min);
    await two.pay(10, name: 'Imran Test', tid: 'T2BBBB', receivedAt: t + 2 * _min);
    expect(_of(await _submit(two, _unnamed(time: t), 'a')), 'NO_PAYMENT_FOUND');
    // A payment that is already fulfilled is not one that fits; one unclaimed left still counts alone.
    final used = Rig(gate: FakeGate());
    addTearDown(used.close);
    used.clock.now = at(15, 0);
    final done = await used.pay(10, name: 'Imran Test', tid: 'T3CCCC', receivedAt: t + _min);
    await used.ledger.fulfill(done, at(14, 45));
    final keep = await used.pay(10, name: 'Rawal Abbas', tid: 'T4DDDD', receivedAt: t + 2 * _min);
    expect((await _submit(used, _unnamed(time: t), 'a')).check.matchedPaymentId, keep);
    // No time, or a name that is shown, never takes this path.
    expect(_of(await _submit(r, const ReceiptFields(amountPaisa: 1000), 'b')), 'NO_PAYMENT_FOUND');
    expect(_of(await _submit(r, _unnamed(time: t, name: 'someone else'), 'c')), 'NO_PAYMENT_FOUND');

    // Linking: only the payment shown, picked explicitly (the screen asks for the PIN first).
    expect(await r.actions.claimLock.run(o.check.id), isA<ActionRefused>(), reason: 'no blind link');
    expect(await r.actions.claimLock.run(o.check.id, paymentId: id + 99), isA<ActionRefused>());
    expect(await r.actions.claimLock.run(o.check.id, paymentId: id), isA<ActionDone>());
    final linked = (await r.flow.outcome(o.check.id))!;
    expect(linked.check.status, CheckStatus.claimed);
    expect(_of(linked), 'NO_PAYMENT_FOUND (SENDER_NAME_MISSING)', reason: 'a manual link never turns blue');
    expect((await r.ledger.byId(id))!.status, PaymentStatus.claimed);
    expect(_of((await r.flow.recheck(o.check.id))!), 'NO_PAYMENT_FOUND (SENDER_NAME_MISSING)');
    expect(await r.actions.markFulfilled.run(o.check.id), isA<ActionDone>());
    expect((await r.ledger.byId(id))!.status, PaymentStatus.fulfilled);
    // The payment is used now: the same receipt again has nothing left to fit.
    expect(_of(await _submit(r, _unnamed(time: t), 'd')), 'NO_PAYMENT_FOUND');
  });

  testWidgets(
    '2 · the manual-check screen is orange, names the payment, and offers the owner link, never the blue or green actions',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // The real case: Rs 10 from RAWAL ABBAS at 01:53 Pakistan time (20:53 UTC the evening before).
      final arrived = DateTime.utc(2026, 10, 28, 20, 53, 22).millisecondsSinceEpoch;
      final built = await tester.runAsync(() async {
        final r = Rig(gate: FakeGate());
        r.clock.now = arrived + 3 * _min;
        await r.pay(10, name: 'rawal abbas', receivedAt: arrived);
        final o = await _submit(r, _unnamed(time: arrived - 30 * 1000), 'screen');
        final data = buildVerdictData(o, AppSettings.defaults);
        await r.actions.claimLock.run(o.check.id, paymentId: o.check.matchedPaymentId);
        final linkedData = buildVerdictData((await r.flow.outcome(o.check.id))!, AppSettings.defaults);
        await r.close();
        return (data, linkedData);
      });
      final (data, linkedData) = built!;

      const note =
          "Receipt doesn't show the sender's name. A Rs 10 payment from RAWAL ABBAS arrived at 01:53. "
          "Ask the buyer to expand 'Additional Information' and resend, or confirm yourself.";
      expect(data.nameMissing, isTrue);
      expect(data.manualNote, note);

      final style = VerdictStyle.of(data.state, nameMissing: data.nameMissing);
      expect(style.color, AppColors.multiple, reason: 'orange');
      expect({style.color}.intersection({AppColors.verified, AppColors.likely}), isEmpty);
      expect(style.title, 'Sender not shown');

      VerdictAction? tapped;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: VerdictScreen(data: data, security: _Security(), onAction: (a) => tapped = a),
        ),
      );
      await tester.pump();
      expect(find.text('Sender not shown'), findsOneWidget);
      expect(find.text(note), findsOneWidget);
      expect(find.text('Owner: link this payment'), findsOneWidget);
      expect(find.text('Check again'), findsOneWidget);
      expect(find.text('Reject screenshot'), findsOneWidget);
      for (final never in [
        'Link payment to this order',
        'Confirm order',
        'Payment received',
        'Bank transfer matched',
      ]) {
        expect(find.text(never), findsNothing, reason: never);
      }
      // The payer, the amount and the time are the big text on the card.
      expect(find.text('RAWAL ABBAS'), findsOneWidget);
      expect(find.text('Rs 10'), findsWidgets);
      expect(find.textContaining('1:53 AM'), findsWidgets);
      final bigName = tester.widget<Text>(find.text('RAWAL ABBAS'));
      expect(bigName.style!.fontSize, greaterThanOrEqualTo(28));

      // "Ask buyer to resend" copies one message, English then Urdu.
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied.add((call.arguments as Map)['text'] as String);
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await tester.ensureVisible(find.text('Ask buyer to resend'));
      await tester.tap(find.text('Ask buyer to resend'));
      await tester.pump();
      expect(copied, [resendMessage]);
      expect(resendMessage, startsWith(resendMessageEnglish));
      expect(resendMessage, endsWith(resendMessageUrdu));
      expect(RegExp(r'[\u0600-\u06FF]').hasMatch(resendMessageUrdu), isTrue);
      expect(resendMessageEnglish, contains('Additional Information'));
      expect(resendMessage, isNot(contains('Rs')), reason: 'no payment details go into the message');
      expect(find.text('Message copied: English and Urdu'), findsOneWidget);

      await tester.tap(find.text('Owner: link this payment'));
      expect(tapped, VerdictAction.ownerLinkUnnamed, reason: 'the screen asks for the owner PIN before linking');

      // Once linked it is still orange, and offers Confirm order or Unlink.
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: VerdictScreen(data: linkedData, security: _Security(), onAction: (_) {}),
        ),
      );
      await tester.pump();
      expect(linkedData.linked && linkedData.nameMissing, isTrue);
      expect(find.text('Confirm order'), findsOneWidget);
      expect(find.text('Unlink payment (order cancelled)'), findsOneWidget);
      expect(find.text('Owner: link this payment'), findsNothing);
    },
  );
}
