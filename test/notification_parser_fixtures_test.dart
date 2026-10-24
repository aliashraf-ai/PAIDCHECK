import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Notification Rules Fixtures (§7.3, §15.1)', () {
    late Map<String, dynamic> rules;

    setUpAll(() {
      final file = File('assets/rules/notification_rules.json');
      rules = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    });

    test('all notification fixtures match expectations against rules', () {
      final fixturesDir = Directory('test/fixtures/notifications');
      final fixtureFiles = fixturesDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('_fixtures.json'))
          .toList();

      expect(fixtureFiles.isNotEmpty, true);

      final packages = rules['packages'] as Map<String, dynamic>;

      var positiveCount = 0;
      var negativeCount = 0;

      for (final f in fixtureFiles) {
        final list = jsonDecode(f.readAsStringSync()) as List<dynamic>;

        for (final item in list) {
          final fixture = item as Map<String, dynamic>;
          final id = fixture['id'] as String;
          final package = fixture['package'] as String;
          final title = fixture['title'] as String?;
          final text = fixture['text'] as String;
          final expected = fixture['expected'] as Map<String, dynamic>;
          final shouldMatch = expected['should_match'] as bool;

          final combined = '${title != null ? "$title " : ""}$text'.trim();

          final packageRules = packages[package] as Map<String, dynamic>?;
          expect(packageRules, isNotNull, reason: 'Package $package not found in rules for fixture $id');

          final ruleList = packageRules!['rules'] as List<dynamic>;
          Map<String, dynamic>? matchedRule;
          RegExpMatch? regMatch;

          for (final r in ruleList) {
            final ruleMap = r as Map<String, dynamic>;

            // Check must_contain_any
            final mustContain = ruleMap['must_contain_any'] as List<dynamic>?;
            if (mustContain != null && mustContain.isNotEmpty) {
              final found = mustContain.any((term) =>
                  combined.toLowerCase().contains(term.toString().toLowerCase()));
              if (!found) continue;
            }

            // Check must_not_contain_any
            final mustNotContain = ruleMap['must_not_contain_any'] as List<dynamic>?;
            if (mustNotContain != null && mustNotContain.isNotEmpty) {
              final blocked = mustNotContain.any((term) =>
                  combined.toLowerCase().contains(term.toString().toLowerCase()));
              if (blocked) continue;
            }

            var pattern = ruleMap['pattern'] as String;
            if (pattern.startsWith('(?i)')) {
              pattern = pattern.substring(4);
            }
            final regex = RegExp(pattern, caseSensitive: false);
            final m = regex.firstMatch(combined);
            if (m != null) {
              matchedRule = ruleMap;
              regMatch = m;
              break;
            }
          }

          if (shouldMatch) {
            positiveCount++;
            expect(matchedRule, isNotNull, reason: 'Fixture $id ($f) should have matched');
            expect(matchedRule!['id'], expected['rule_id'], reason: 'Rule ID mismatch for $id');

            final amount = regMatch!.namedGroup('amount');
            expect(amount, expected['amount'], reason: 'Amount mismatch for $id');

            if (expected.containsKey('name') && expected['name'] != null) {
              expect(regMatch.namedGroup('name'), expected['name'], reason: 'Name mismatch for $id');
            }
            if (expected.containsKey('tid') && expected['tid'] != null) {
              expect(regMatch.namedGroup('tid'), expected['tid'], reason: 'TID mismatch for $id');
            }
            if (expected.containsKey('digits') && expected['digits'] != null) {
              expect(regMatch.namedGroup('digits'), expected['digits'], reason: 'Digits mismatch for $id');
            }
          } else {
            negativeCount++;
            expect(matchedRule, isNull, reason: 'Negative fixture $id ($f) should NOT match');
          }
        }
      }

      expect(positiveCount, greaterThanOrEqualTo(6));
      expect(negativeCount, greaterThanOrEqualTo(6));
    });
  });
}
