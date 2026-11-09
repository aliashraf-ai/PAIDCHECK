import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/core/allowlist.dart';
import 'package:paidcheck/ui/check/reading_screen.dart';
import 'package:paidcheck/ui/check/review_screen.dart';
import 'package:paidcheck/ui/gallery/sample_data.dart';
import 'package:paidcheck/ui/history/resolve_conflict_screen.dart';
import 'package:paidcheck/ui/kit/kit.dart';
import 'package:paidcheck/ui/onboarding/onboarding_screens.dart';
import 'package:paidcheck/ui/paywall/paywall_screen.dart';
import 'package:paidcheck/ui/verdict/order_confirmed_screen.dart';
import 'package:paidcheck/ui/verdict/verdict_screen.dart';
import 'package:paidcheck/ui/view_models.dart';

/// Screens must not clip or overflow from 320 to 480 dp wide and at 1.3x
/// font scale (PRD 10.6). Real glyph metrics matter, so load the font.
Future<void> _loadFont() async {
  final loader = FontLoader('PlusJakartaSans');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    final bytes = File('assets/fonts/PlusJakartaSans-$w.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

const _sizes = [Size(320, 640), Size(360, 800), Size(480, 900)];

Future<void> _pump(WidgetTester t, Widget screen, Size size, double scale) async {
  t.view.physicalSize = size * 2;
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: screen,
    ),
  );
  await t.pump(const Duration(milliseconds: 600));
}

void main() {
  setUpAll(_loadFont);

  final verdicts = <String, VerdictScreenData>{
    'V1': Sample.v1(),
    'V2': Sample.v2(),
    'V2b': Sample.v2b(),
    'V3': Sample.v3(),
    'V4': Sample.v4(),
    'V5': Sample.v5(),
    'V6': Sample.v6(),
    'V7': Sample.v7(),
    'V7b': Sample.v7b(),
    'V7c': Sample.v7c(),
    'V7c linked': Sample.v7c(linked: true),
  };

  group('verdict screens fit every size and 1.3x text', () {
    for (final e in verdicts.entries) {
      for (final size in _sizes) {
        testWidgets('${e.key} @ ${size.width.toInt()}x${size.height.toInt()}', (t) async {
          await _pump(t, VerdictScreen(data: e.value, onAction: (_) {}), size, 1.3);
          expect(t.takeException(), isNull);
        });
      }
    }
  });

  group('verdict copy matches PRD 9.1', () {
    testWidgets('verdict 1 shows exact title, subtitle, actions and footer', (t) async {
      await _pump(t, VerdictScreen(data: Sample.v1(), onAction: (_) {}), _sizes[1], 1);
      expect(find.text('Payment received'), findsOneWidget);
      expect(
        find.text('This exact payment arrived on this phone. Go ahead with the order.'),
        findsOneWidget,
      );
      expect(find.text('Confirm order'), findsOneWidget);
      expect(find.text('Not now'), findsOneWidget);
      expect(find.text(VerdictStyle.footer), findsOneWidget);
      expect(find.text('Rs 2,500'), findsOneWidget);
    });

    testWidgets('no verdict ever uses the word fake', (t) async {
      for (final d in verdicts.values) {
        await _pump(t, VerdictScreen(data: d, onAction: (_) {}), _sizes[1], 1);
        final texts = t.widgetList<Text>(find.byType(Text)).map((w) => w.data ?? '');
        expect(texts.any((s) => s.toLowerCase().contains('fake')), isFalse);
      }
    });

    testWidgets('hold-dispatch variant swaps subtitle and actions', (t) async {
      await _pump(t, VerdictScreen(data: Sample.v2b(), onAction: (_) {}), _sizes[1], 1);
      expect(
        find.text('Large amount — confirm it in your bank app before delivering'),
        findsOneWidget,
      );
      expect(find.text('Link payment & hold order'), findsOneWidget);
      expect(find.text('Owner: confirm in bank app'), findsOneWidget);
    });

    testWidgets('actions report the intent', (t) async {
      VerdictAction? got;
      await _pump(t, VerdictScreen(data: Sample.v7(), onAction: (a) => got = a), _sizes[1], 1);
      await t.tap(find.text('Check again'));
      expect(got, VerdictAction.checkAgain);
      await t.tap(find.text('Reject screenshot'));
      expect(got, VerdictAction.rejectScreenshot);
    });
  });

  group('other screens fit every size and 1.3x text', () {
    final screens = <String, Widget Function()>{
      'Order confirmed': () => OrderConfirmedScreen(
            amountPaisa: 250000,
            payerName: 'Ayesha Khan',
            orderNote: 'Chocolate fudge cake',
            confirmedAt: DateTime.now().millisecondsSinceEpoch,
            transactionId: '8T4K2M9QXL',
            onNext: () {},
            onHome: () {},
          ),
      'Reading': () => const ReadingScreen(step: 1, amountText: 'Rs 2,500'),
      'Review': () => ReviewScreen(
            initialAmountPaisa: 250000,
            initialTid: '8T4K2M9QXL',
            initialName: 'Ayesha Khan',
            network: 'JazzCash',
            onBack: () {},
            onSubmit: (_) {},
          ),
      'Review (unclear ID)': () => ReviewScreen(
            initialAmountPaisa: 320000,
            tidUnclear: true,
            onBack: () {},
            onSubmit: (_) {},
          ),
      'Resolve conflict': () => ResolveConflictScreen(
            amountPaisa: 400000,
            from: 'Zara Ali',
            via: 'Raast · UBL · 2:05 PM',
            orderA: const OrderView(label: 'Order A', detail: 'Claimed 2:10 PM · Birthday cake #A-118'),
            orderB: const OrderView(label: 'Order B', detail: 'Scanned 4:20 PM · Cupcakes ×12'),
            onResolve: (_) {},
          ),
      'Paywall': () => PaywallScreen(limitReached: true, onEnterKey: () {}),
      'Welcome': () => WelcomeScreen(onNext: () {}),
      'How it works': () => HowItWorksScreen(onBack: () {}, onNext: () {}),
      'Who built this': () => WhoBuiltScreen(onBack: () {}, onNext: () {}),
      'Disclosure': () => DisclosureScreen(onBack: () {}, onAgree: () {}),
      'Notification access': () => NotificationAccessScreen(
            enabled: false,
            onBack: () {},
            onOpenSettings: () {},
            onContinue: () {},
          ),
      'Wallet apps': () => ChooseWalletAppsScreen(
            apps: const [
              WalletApp(package: 'a', network: 'jazzcash', name: 'JazzCash', initials: 'JC', installed: true),
              WalletApp(package: 'b', network: 'bank_hbl', name: 'HBL Mobile', initials: 'HB', installed: false),
            ],
            selected: const {'a'},
            onBack: () {},
            onToggle: (_, _) {},
            onContinue: () {},
          ),
      'Battery': () => BatteryScreen(
            guide: BatteryGuide.forManufacturer('Xiaomi'),
            detected: true,
            done: const [true, true, false],
            onBack: () {},
            onToggle: (_) {},
            onOpenSettings: () {},
            onContinue: () {},
          ),
      'Business phone': () => BusinessPhoneScreen(
            checked: const [true, true, false],
            onBack: () {},
            onToggle: (_) {},
            onContinue: () {},
          ),
      'All set': () => AllSetScreen(
            listening: true,
            walletApps: 5,
            batteryDone: 2,
            batteryTotal: 3,
            startedAt: DateTime.now().millisecondsSinceEpoch,
            onFinish: () {},
          ),
    };

    for (final e in screens.entries) {
      for (final size in _sizes) {
        testWidgets('${e.key} @ ${size.width.toInt()}x${size.height.toInt()}', (t) async {
          await _pump(t, e.value(), size, 1.3);
          expect(t.takeException(), isNull);
        });
      }
    }
  });

  group('review form', () {
    testWidgets('Check payment is disabled until an amount is entered', (t) async {
      ReviewResult? result;
      await _pump(
        t,
        ReviewScreen(onBack: () {}, onSubmit: (r) => result = r),
        _sizes[1],
        1,
      );
      await t.tap(find.text('Check payment'));
      expect(result, isNull);

      await t.enterText(find.byType(TextField).first, '1,500');
      await t.pump();
      await t.tap(find.text('Check payment'));
      expect(result?.amountPaisa, 150000);
    });
  });
}
