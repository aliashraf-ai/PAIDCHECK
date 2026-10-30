import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/state/providers.dart';
import 'package:paidcheck/ui/gallery/gallery_scope.dart';
import 'package:paidcheck/ui/kit/kit.dart';
import 'package:paidcheck/ui/settings/settings_screen.dart';

void main() {
  testWidgets(
    'Settings has License, Privacy policy and About (with the app version); About says what goes online',
    (t) async {
      t.view.physicalSize = const Size(360, 2600) * 2;
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);

      await t.pumpWidget(
        ProviderScope(
          overrides: [appVersionProvider.overrideWith((ref) async => '1.2.3 (45)')],
          child: GalleryScope(
            config: const GalleryConfig(),
            child: MaterialApp(theme: buildAppTheme(), home: const SettingsScreen()),
          ),
        ),
      );
      await t.pumpAndSettle();

      expect(find.text('License'), findsOneWidget);
      expect(find.text('Privacy policy'), findsOneWidget);
      expect(find.text('About'), findsOneWidget);
      expect(find.text('1.2.3 (45)'), findsOneWidget, reason: 'the version sits on the About row');

      // The policy link is not published yet: say so instead of doing nothing.
      await t.tap(find.text('Privacy policy'));
      await t.pump();
      expect(find.text("The privacy policy link isn't published yet."), findsOneWidget);
      await t.pumpAndSettle(const Duration(seconds: 5));

      await t.tap(find.text('About'));
      await t.pumpAndSettle();
      expect(find.text('Version 1.2.3 (45)'), findsOneWidget);
      expect(find.textContaining('license server'), findsOneWidget);
      expect(find.textContaining('never leaves your phone'), findsOneWidget);
    },
  );
}
