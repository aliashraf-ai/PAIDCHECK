import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Module 8 structure: the bridge is split into interfaces, only `lib/bridge`
/// touches platform channels, no file grows past ~300 lines, and the privacy
/// docs match what the app sends.
void main() {
  final libFiles = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart'))
      .toList();
  String rel(File f) => p.relative(f.path, from: 'lib').replaceAll(r'\', '/');

  test('bridge ports are interfaces, only lib/bridge uses platform channels, no file is over ~300 lines', () {
    expect(File('lib/bridge/paidcheck_channel.dart').existsSync(), isFalse);
    for (final port in ['listener_port', 'device_port', 'simulator_port', 'inbox_port']) {
      expect(File('lib/bridge/$port.dart').readAsStringSync(), contains('abstract interface class'), reason: port);
    }

    const limit = 310; // "about 300"
    final bad = <String>[];
    for (final f in libFiles) {
      final text = f.readAsStringSync();
      final r = rel(f);
      if (text.contains('PaidCheckBridge')) bad.add('$r still mentions PaidCheckBridge');
      if (!r.startsWith('bridge/') && (text.contains('MethodChannel(') || text.contains('EventChannel('))) {
        bad.add('$r creates a platform channel outside lib/bridge');
      }
      if (r.startsWith('ui/') && text.contains('bridge/channel.dart')) bad.add('$r imports the raw channel');
      final lines = f.readAsLinesSync().length;
      if (lines > limit) bad.add('$r is $lines lines');
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('the privacy docs say what goes to the license server and that payment data never leaves the phone', () {
    for (final doc in ['docs/privacy_policy.md', 'docs/data_safety.md']) {
      final text = File(doc).readAsStringSync().toLowerCase();
      for (final must in ['license key', 'install id', 'hashed device id']) {
        expect(text, contains(must), reason: '$doc should mention "$must"');
      }
      expect(text, matches(RegExp(r'never leaves (the|your) phone')), reason: doc);
      expect(text, isNot(contains('no internet')), reason: '$doc must not claim PaidCheck is offline-only');
      expect(text, isNot(contains('no servers')), reason: '$doc must not claim there are no servers');
    }
    // The client sends nothing beyond what the docs list (architecture_test enforces this too).
    final client = File('lib/billing/license_client.dart').readAsStringSync();
    expect(client, contains("'key': key, 'installId': installId"));
    expect(client, contains("'deviceKey': deviceKey, 'installId': installId"));
  });
}
