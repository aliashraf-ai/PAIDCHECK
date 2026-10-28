import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/bridge/host_port.dart';
import 'package:paidcheck/ui/gallery/sample_data.dart';
import 'package:paidcheck/ui/kit/tokens.dart';
import 'package:paidcheck/ui/payments/payments_screen.dart';
import 'package:paidcheck/ui/verdict/verdict_screen.dart';
import 'package:paidcheck/ui/view_models.dart';
import 'package:paidcheck/state/providers.dart';

class _Security implements ScreenSecurity {
  final calls = <bool>[];
  @override
  Future<void> setSecure(bool on) async => calls.add(on);
}

Widget _app(Widget child) => MaterialApp(theme: buildAppTheme(), home: child);

void main() {
  testWidgets('7 · verdict screens: all 7 states with the PRD actions, FLAG_SECURE while shown, no share or export', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final security = _Security();

    final cases = <(VerdictScreenData, String)>[
      (Sample.v1(), 'Confirm order'),
      (Sample.v2(), 'Link payment to this order'),
      (Sample.v2b(), 'Link payment & hold order'),
      (Sample.v3(), 'Check again'),
      (Sample.v4(), 'Reject screenshot'),
      (Sample.v5(), 'Owner: choose an order'),
      (Sample.v6(), 'I checked — mark as used'),
      (Sample.v7(), 'Check again'),
      (Sample.v7b(), 'Reject screenshot'),
    ];
    final forbidden = RegExp(r'\b(share|export|forward|save)\b', caseSensitive: false);

    for (final (data, primary) in cases) {
      security.calls.clear();
      VerdictAction? tapped;
      await tester.pumpWidget(_app(VerdictScreen(
        data: data,
        security: security,
        onAction: (a) => tapped = a,
        onEditDetails: () {},
        editLabel: 'Editing starts a new check (3 left this week)',
      )));
      await tester.pump();

      expect(security.calls, [true], reason: '${data.state} turns FLAG_SECURE on');
      expect(find.text(primary), findsOneWidget, reason: '${data.state} primary action');
      expect(find.text('Editing starts a new check (3 left this week)'), findsOneWidget);
      expect(find.text(VerdictStyleFooter.text), findsOneWidget);

      final texts = tester.widgetList<Text>(find.byType(Text)).map((t) => t.data ?? '').join('\n');
      expect(forbidden.hasMatch(texts), isFalse, reason: '${data.state} has no share/export action');
      expect(find.byIcon(Icons.share), findsNothing);

      await tester.tap(find.text(primary));
      expect(tapped, isNotNull);

      await tester.pumpWidget(_app(const SizedBox())); // leaving the screen
      expect(security.calls, [true, false], reason: '${data.state} clears FLAG_SECURE on exit');
    }
  });

  testWidgets('8 · Payments: free plan sees the total and a locked card, no rows; Pro sees every row', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    Future<void> show({required bool pro}) async {
      await tester.pumpWidget(ProviderScope(
        key: ValueKey(pro), // a fresh scope per plan
        overrides: [
          planProvider.overrideWith((ref) async => PlanInfo(isPro: pro, freeChecksLeft: 3)),
          paymentsProvider.overrideWith((ref) => Stream.value(Sample.payments())),
        ],
        child: _app(PaymentsScreen(onUpgrade: () {})),
      ));
      await tester.pumpAndSettle();
    }

    await show(pro: false);
    expect(find.text('Received today'), findsOneWidget, reason: "today's total stays visible");
    expect(find.text('See every payment with Pro'), findsOneWidget);
    expect(find.text('Ayesha Khan'), findsNothing, reason: 'rows are not rendered on the free plan');
    expect(find.text('Hira Siddiqui'), findsNothing);

    await show(pro: true);
    expect(find.text('See every payment with Pro'), findsNothing);
    expect(find.text('Ayesha Khan'), findsOneWidget);
  });
}

/// The exact footer from PRD §9.1, repeated here so the test fails if it changes.
class VerdictStyleFooter {
  static const text =
      'Based on payment notifications on this phone. If in doubt, confirm in your bank app.';
}
