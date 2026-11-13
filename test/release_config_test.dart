import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _read(String path) => File(path).readAsStringSync();

List<File> _dart(String dir) =>
    Directory(dir).listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')).toList();

String _rel(File f) => f.path.replaceAll('\\', '/');

void main() {
  test('1 · release: nothing is backed up, the key is outside the repo, and receipts are read exactly as in debug', () {
    // Backup and device transfer: every domain excluded, in both mechanisms, and wired in the manifest.
    final manifest = _read('android/app/src/main/AndroidManifest.xml');
    expect(manifest, contains('android:allowBackup="false"'));
    expect(manifest, contains('android:dataExtractionRules="@xml/data_extraction_rules"'));
    expect(manifest, contains('android:fullBackupContent="@xml/backup_rules"'));
    final rules = _read('android/app/src/main/res/xml/data_extraction_rules.xml');
    for (final section in ['cloud-backup', 'device-transfer']) {
      final body = RegExp('<$section>([\\s\\S]*?)</$section>').firstMatch(rules)!.group(1)!;
      for (final domain in ['root', 'file', 'database', 'sharedpref', 'external']) {
        expect(body, contains('<exclude domain="$domain" />'), reason: '$section excludes $domain');
      }
      expect(body, isNot(contains('<include')), reason: '$section includes nothing');
    }
    final old = _read('android/app/src/main/res/xml/backup_rules.xml');
    for (final domain in ['root', 'file', 'database', 'sharedpref', 'external']) {
      expect(old, contains('<exclude domain="$domain" path="." />'));
    }

    // Signing: the key and passwords are read from outside the repo; none is in the build files; the
    // ignore file keeps keystores and the release folder out of git.
    final gradle = _read('android/app/build.gradle.kts');
    expect(gradle, contains('.paidcheck-signing'));
    expect(gradle, contains('PAIDCHECK_SIGNING_DIR'));
    expect(gradle, isNot(contains('storePassword = "')));
    expect(gradle, isNot(contains('keyPassword = "')));
    // R8 is off in release: with it on, ML Kit text recognition crashed on start (NullPointerException in the
    // recognizer's constructor) and no receipt was read. Nothing is minified, shrunk or obfuscated.
    expect(gradle, contains('isMinifyEnabled = false'));
    expect(gradle, contains('isShrinkResources = false'));
    expect(gradle, isNot(contains('proguardFiles')));
    expect(File('android/app/proguard-rules.pro').existsSync(), isFalse);
    final ignore = _read('.gitignore');
    for (final pattern in ['/release/', '*.jks', '*.keystore', 'key.properties']) {
      expect(ignore, contains(pattern));
    }
    final tracked = Process.runSync('git', ['ls-files']).stdout as String;
    expect(RegExp(r'\.jks$|\.keystore$|key\.properties$|^release/', multiLine: true).hasMatch(tracked), isFalse);
    expect(RegExp(r'^version: 1\.0\.0\+\d+$', multiLine: true).hasMatch(_read('pubspec.yaml')), isTrue);

    // Release reads receipts like debug: debug mode may only switch on the raw-text box and the developer
    // tools, never the reading, matching or actions; and `kReleaseMode` is not used at all.
    const debugOnly = {
      'lib/state/check_providers.dart', // captureDebugText: the raw OCR text for the review form
      'lib/ui/check/review_screen.dart', // the raw OCR box
      'lib/ui/settings/settings_screen.dart', // the developer tools group
      'lib/ui/settings/settings_dev_tools.dart',
      'lib/ui/gallery/sample_data.dart',
      'lib/ui/gallery/design_gallery.dart',
    };
    for (final f in _dart('lib')) {
      final path = _rel(f);
      final text = f.readAsStringSync();
      expect(text.contains('kReleaseMode'), isFalse, reason: path);
      if (text.contains('kDebugMode') && !debugOnly.contains(path)) {
        fail('$path branches on kDebugMode but is not on the debug-only list');
      }
    }
    for (final dir in ['lib/check', 'lib/matcher', 'lib/actions', 'lib/ledger', 'lib/core']) {
      for (final f in _dart(dir)) {
        expect(f.readAsStringSync().contains('kDebugMode'), isFalse, reason: '${_rel(f)} is the same in release');
      }
    }
    // The same on the native side: reading a notification never checks the build type.
    for (final name in ['NotificationParser', 'GenericExtractor', 'NotificationPipeline', 'NotificationRules']) {
      final kt = _read('android/app/src/main/kotlin/com/paidcheck/app/listener/$name.kt');
      expect(kt.contains('BuildConfig') || kt.contains('IS_DEBUG'), isFalse, reason: name);
    }
  });
}
