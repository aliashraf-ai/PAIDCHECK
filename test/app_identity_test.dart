import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _read(String path) => File(path).readAsStringSync();

void main() {
  const res = 'android/app/src/main/res';

  test(
    '1 · the launcher icon is the PaidCheck shield: adaptive with a monochrome layer, theme colours, label PaidCheck',
    () {
      final manifest = _read('android/app/src/main/AndroidManifest.xml');
      expect(manifest, contains('android:label="PaidCheck"'));
      expect(manifest, contains('android:icon="@mipmap/ic_launcher"'));
      expect(manifest, contains('android:roundIcon="@mipmap/ic_launcher_round"'));

      // Adaptive icon with a background, a foreground and a one-colour layer for themed icons.
      for (final name in ['ic_launcher', 'ic_launcher_round']) {
        final xml = _read('$res/mipmap-anydpi-v26/$name.xml');
        expect(xml, contains('<adaptive-icon'));
        expect(xml, contains('<background android:drawable="@color/ic_launcher_background"'));
        expect(xml, contains('<foreground android:drawable="@drawable/ic_launcher_foreground"'));
        expect(xml, contains('<monochrome android:drawable="@drawable/ic_launcher_monochrome"'));
      }

      // Theme colours: the ink background and the "verified" green check, from lib/ui/kit/tokens.dart.
      final tokens = _read('lib/ui/kit/tokens.dart');
      String hex(String token) {
        final m = RegExp('static const $token = Color\\(0xFF([0-9A-Fa-f]{6})\\)').firstMatch(tokens)!;
        return m.group(1)!.toUpperCase();
      }

      expect(_read('$res/values/ic_launcher_background.xml').toUpperCase(), contains('#${hex('ink900')}'));
      final foreground = _read('$res/drawable/ic_launcher_foreground.xml').toUpperCase();
      expect(foreground, contains('#${hex('verified')}'), reason: 'the check');
      expect(foreground, contains('#${hex('canvas')}'), reason: 'the shield');

      // Both layers are vectors inside the 66dp safe zone of the 108dp canvas, and the one-colour layer is
      // a single colour (the system tints it).
      for (final name in ['ic_launcher_foreground', 'ic_launcher_monochrome']) {
        final xml = _read('$res/drawable/$name.xml');
        expect(xml, contains('android:viewportWidth="108"'));
        final nums = RegExp(r'pathData="([^"]+)"')
            .allMatches(xml)
            .expand((m) => RegExp(r'-?\d+(?:\.\d+)?').allMatches(m.group(1)!).map((n) => double.parse(n.group(0)!)))
            .toList();
        for (var i = 0; i + 1 < nums.length; i += 2) {
          // Path data is x,y pairs (M, L and C all take pairs): everything stays within 21..87.
          expect(nums[i], inInclusiveRange(21, 87), reason: '$name x ${nums[i]}');
          expect(nums[i + 1], inInclusiveRange(21, 87), reason: '$name y ${nums[i + 1]}');
        }
      }
      final mono = _read('$res/drawable/ic_launcher_monochrome.xml');
      expect(
        RegExp(r'#[0-9A-Fa-f]{6,8}')
            .allMatches(mono)
            .map((m) => m.group(0)!.toUpperCase())
            .toSet()
            .difference({'#000000', '#00000000'}),
        isEmpty,
      );

      // The Flutter default icon is gone, so it can never show.
      expect(
        Directory(res)
            .listSync()
            .whereType<Directory>()
            .map((d) => d.path.split(RegExp(r'[\\/]')).last)
            .where((n) => n.startsWith('mipmap-') && n != 'mipmap-anydpi-v26'),
        isEmpty,
      );
    },
  );
}
