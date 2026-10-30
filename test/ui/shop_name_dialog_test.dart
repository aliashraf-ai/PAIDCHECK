import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/ui/settings/shop_name_dialog.dart';

void main() {
  testWidgets('Cancel closes the shop name dialog without a framework error', (tester) async {
    String? result = 'untouched';
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async =>
              result = await showDialog<String>(context: context, builder: (_) => const ShopNameDialog(current: 'Sweet Crumbs')),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Sweet Crumbs'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(result, isNull);
    expect(find.byType(ShopNameDialog), findsNothing);
  });
}
