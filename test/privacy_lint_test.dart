import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Privacy Rules Enforcement (§7.1, §12.1, §12.3)', () {
    test('no Log.*, println or debugPrint in listener/ or ingestor contain notification variables', () {
      final listenerDir =
          Directory('android/app/src/main/kotlin/com/paidcheck/app/listener');
      expect(listenerDir.existsSync(), true);

      final ktFiles = listenerDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.kt'))
          .toList();

      expect(ktFiles.isNotEmpty, true);

      final forbiddenRegexes = [
        RegExp(r'Log\.[vidwe]\s*\(.*?(?:title|text|bigText|parsed|amount|sender|extras|sbn|raw).*?\)', caseSensitive: false),
        RegExp(r'println\s*\(.*?(?:title|text|bigText|parsed|amount|sender|extras|sbn|raw).*?\)', caseSensitive: false),
        RegExp(r'System\.out\.print.*?(?:title|text|bigText|parsed|amount|sender|extras|sbn|raw)', caseSensitive: false),
        RegExp(r'System\.err\.print.*?(?:title|text|bigText|parsed|amount|sender|extras|sbn|raw)', caseSensitive: false),
      ];

      for (final file in ktFiles) {
        final content = file.readAsStringSync();
        for (final regex in forbiddenRegexes) {
          final match = regex.firstMatch(content);
          expect(
            match,
            isNull,
            reason:
                'Privacy violation in ${file.path}: Found logging of notification content: "${match?.group(0)}"',
          );
        }
      }

      // Check Dart side
      final dartDir = Directory('lib/ledger');
      if (dartDir.existsSync()) {
        final dartFiles = dartDir.listSync().whereType<File>().where((f) => f.path.endsWith('.dart'));
        final forbiddenDartRegexes = [
          RegExp(r'debugPrint\s*\(.*?(?:notification|raw|text|amount|sender).*?\)', caseSensitive: false),
          RegExp(r'print\s*\(.*?(?:notification|raw|text|amount|sender).*?\)', caseSensitive: false),
        ];

        for (final file in dartFiles) {
          final content = file.readAsStringSync();
          for (final regex in forbiddenDartRegexes) {
            final match = regex.firstMatch(content);
            expect(
              match,
              isNull,
              reason:
                  'Privacy violation in ${file.path}: Found logging of notification content: "${match?.group(0)}"',
            );
          }
        }
      }
    });
  });
}
