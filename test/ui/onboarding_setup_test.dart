import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/ui/kit/kit.dart';
import 'package:paidcheck/ui/onboarding/onboarding_screens.dart';

/// Real glyph metrics, as in ui_layout_test: the default test font is far wider.
Future<void> _loadFont() async {
  final loader = FontLoader('PlusJakartaSans');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    final bytes = File('assets/fonts/PlusJakartaSans-$w.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

Future<void> _pump(WidgetTester t, Widget screen) async {
  t.view.physicalSize = const Size(360, 900) * 2;
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(theme: buildAppTheme(), home: screen));
  await t.pump(const Duration(milliseconds: 300));
}

void main() {
  setUpAll(_loadFont);

  test('battery guide: Xiaomi, Oppo, Vivo, Infinix and Tecno each get their own steps; others a safe default', () {
    final cases = {
      'Xiaomi': 'Xiaomi',
      'Redmi': 'Xiaomi',
      'POCO': 'Xiaomi',
      'OPPO': 'Oppo',
      'realme': 'Oppo',
      'OnePlus': 'Oppo',
      'vivo': 'Vivo',
      'iQOO': 'Vivo',
      'INFINIX': 'Infinix',
      'TECNO': 'Tecno',
      'itel': 'itel',
      'samsung': 'Samsung',
      'Google': 'This phone',
      'unknown': 'This phone',
      '': 'This phone',
    };
    for (final e in cases.entries) {
      final g = BatteryGuide.forManufacturer(e.key);
      expect(g.brand, e.value, reason: e.key);
      expect(g.steps, hasLength(3), reason: '${e.key}: autostart, battery, lock in recents');
      expect(g.steps.every((s) => s.$1.isNotEmpty && s.$2.isNotEmpty), isTrue);
    }
    // Tecno and Infinix name their own brand in the reason, not each other's.
    expect(BatteryGuide.forManufacturer('TECNO').reason, startsWith('Tecno'));
    expect(BatteryGuide.forManufacturer('INFINIX').reason, startsWith('Infinix'));
  });

  testWidgets(
    'notification access page shows the "Allow restricted settings" hint only while access is off, and can open App info',
    (t) async {
      var opened = 0;
      Widget page({required bool enabled}) => NotificationAccessScreen(
        enabled: enabled,
        onBack: () {},
        onOpenSettings: () {},
        onOpenAppInfo: () => opened++,
        onContinue: () {},
      );

      await _pump(t, page(enabled: false));
      expect(find.textContaining('Allow restricted settings'), findsOneWidget);
      await t.ensureVisible(find.text('Open App info'));
      await t.tap(find.text('Open App info'));
      expect(opened, 1);

      await _pump(t, page(enabled: true));
      expect(find.textContaining('Allow restricted settings'), findsNothing);
      expect(find.text('Open App info'), findsNothing);
    },
  );
}
