import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/ui/gallery/gallery_scope.dart';
import 'package:paidcheck/ui/home/home_screen.dart';
import 'package:paidcheck/ui/kit/kit.dart';
import 'package:paidcheck/ui/view_models.dart';

Future<void> _loadFont() async {
  final loader = FontLoader('PlusJakartaSans');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    final bytes = File('assets/fonts/PlusJakartaSans-$w.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

void main() {
  setUpAll(_loadFont);

  testWidgets(
    'Home lists only checks that still need something, says what each needs, and tapping one hands it to the app',
    (t) async {
      t.view.physicalSize = const Size(360, 1200) * 2;
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      final opened = <CheckView>[];

      // Sample checks: fulfilled x3, rejected x1 (all finished), plus linked, on hold and waiting.
      await t.pumpWidget(
        GalleryScope(
          config: const GalleryConfig(),
          child: MaterialApp(
            theme: buildAppTheme(),
            home: HomeScreen(
              onPickGallery: () {},
              onOpenCheck: opened.add,
              onSeeAll: () {},
              onUpgrade: () {},
            ),
          ),
        ),
      );
      await t.pumpAndSettle();

      expect(find.text('Needs attention'), findsOneWidget);
      expect(find.text('Linked — not confirmed yet'), findsOneWidget);
      expect(find.text('Two orders, one payment'), findsOneWidget);
      expect(find.text('Waiting for payment'), findsOneWidget);
      // Finished checks stay in History; they are not here, not even the rejected "already used" one.
      expect(find.text('Screenshot already used'), findsNothing);
      expect(find.text('Payment found — confirm the order'), findsNothing);

      await t.tap(find.text('Linked — not confirmed yet'));
      await t.tap(find.text('Waiting for payment'));
      expect(opened.map((c) => c.id), [127, 125]);
      expect(
        opened.every((c) => c.needsAction),
        isTrue,
        reason: 'only open, linked or frozen checks can be opened from here',
      );
    },
  );
}
