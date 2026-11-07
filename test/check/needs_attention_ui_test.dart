import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/core/models/models.dart';
import 'package:paidcheck/core/pin_service.dart';
import 'package:paidcheck/state/providers.dart';
import 'package:paidcheck/ui/check/check_flow_screen.dart';
import 'package:paidcheck/ui/kit/kit.dart';

import 'check_rig.dart';

class _Pin extends PinService {
  @override
  Future<bool> get isSet async => true;
  @override
  Future<int> get length async => 4;
  @override
  Duration? get lockedFor => null;
  @override
  Future<PinResult> verify(String pin) async => pin == '1234' ? PinResult.ok : PinResult.wrong;
}

class _Settings extends SettingsNotifier {
  @override
  Future<AppSettings> build() async => AppSettings.defaults;
}

Future<void> _loadFont() async {
  final loader = FontLoader('PlusJakartaSans');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    final bytes = File('assets/fonts/PlusJakartaSans-$w.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

int finished = 0; // how many times the screen asked to close

void main() {
  setUpAll(_loadFont);

  /// Opens a stored check the way tapping it in Needs attention does.
  Future<void> open(WidgetTester t, Rig r, int checkId) async {
    t.view.physicalSize = const Size(360, 900) * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    finished = 0;
    await t.pumpWidget(
      const SizedBox(),
    ); // a new route in the app: never reuse the last screen's state
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          checkFlowProvider.overrideWith((ref) async => r.flow),
          checkActionsProvider.overrideWithValue(r.actions),
          settingsProvider.overrideWith(_Settings.new),
          planProvider.overrideWith((ref) async => const PlanInfo(isPro: true, freeChecksLeft: 3)),
          pinServiceProvider.overrideWithValue(_Pin()),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: CheckFlowScreen.resume(checkId: checkId, onFinish: () => finished++),
        ),
      ),
    );
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester t, String text) async {
    await t.ensureVisible(find.text(text));
    await t.tap(find.text(text));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pumpAndSettle();
  }

  Future<void> pin(WidgetTester t) async {
    for (final d in ['1', '2', '3', '4']) {
      await t.tap(find.text(d).first);
      await t.pump(const Duration(milliseconds: 50));
    }
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await t.pumpAndSettle();
  }

  testWidgets(
    'a check reopened from Needs attention shows its own actions; Dismiss, Unlink and a conflict all work (owner PIN where a payment is held)',
    (t) async {
      final r = Rig(gate: FakeGate());
      r.clock.now = now0;

      final waiting = (await t.runAsync(() => r.scan(r.receipt(1800, name: 'Imran Ali'))))!;
      await t.runAsync(() => r.pay(2200, name: 'Sana Malik'));
      final linked = (await t.runAsync(() => r.scan(r.receipt(2200, name: 'Sana Malik'))))!;
      await t.runAsync(() => r.actions.claimLock.run(linked.check.id));
      await t.runAsync(() => r.pay(2500, name: 'Bilal Ahmed'));
      final a = (await t.runAsync(() => r.scan(r.receipt(2500, name: 'Bilal Ahmed'))))!;
      await t.runAsync(() => r.actions.claimLock.run(a.check.id));
      final b = (await t.runAsync(() => r.scan(r.receipt(2500, name: 'Bilal Ahmed'))))!;
      Future<ScreenshotCheck> now(int id) async => (await t.runAsync(() => r.checks.byId(id)))!;

      // Waiting for payment: Check again / Reject, plus Dismiss. Dismiss needs no PIN (no payment is held).
      await open(t, r, waiting.check.id);
      expect(find.text('Check again'), findsOneWidget);
      expect(find.text('Reject screenshot'), findsOneWidget);
      await tapText(t, 'Dismiss this check');
      expect(find.text('Dismiss this check?'), findsOneWidget);
      await tapText(t, 'Dismiss');
      expect((await now(waiting.check.id)).status, CheckStatus.rejected);
      expect(finished, 1, reason: 'leaves the screen, back to Home');

      // Linked: Confirm / Unlink, never "Link payment" again. Unlink asks for the PIN, then the check is open again.
      await open(t, r, linked.check.id);
      expect(find.text('Confirm order'), findsOneWidget);
      expect(find.text('Unlink payment (order cancelled)'), findsOneWidget);
      expect(find.text('Link payment to this order'), findsNothing);
      await tapText(t, 'Unlink payment (order cancelled)');
      expect(find.textContaining('owner action'), findsOneWidget);
      await pin(t);
      expect((await now(linked.check.id)).status, CheckStatus.open);
      expect(
        find.text('Link payment to this order'),
        findsOneWidget,
        reason: 'reloaded as a fresh open check',
      );

      // Conflict, opened from the EARLIER order: Resolve Conflict is offered; Dismiss needs the PIN and the other order keeps the payment.
      await open(t, r, a.check.id);
      expect((await now(a.check.id)).status, CheckStatus.frozen);
      expect(find.text('Owner: choose an order'), findsOneWidget);
      await tapText(t, 'Dismiss this check');
      await tapText(t, 'Dismiss');
      expect(
        find.textContaining('owner action'),
        findsOneWidget,
        reason: 'a held payment needs the Owner PIN',
      );
      expect(
        (await now(a.check.id)).status,
        CheckStatus.frozen,
        reason: 'nothing changes before the PIN',
      );
      await pin(t);
      expect((await now(a.check.id)).status, CheckStatus.rejected);
      expect(
        (await now(b.check.id)).status,
        CheckStatus.claimed,
        reason: 'the other order now holds the payment',
      );
      expect(finished, 1);
      await t.runAsync(r.close);
    },
  );
}
