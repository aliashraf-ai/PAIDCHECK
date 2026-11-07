import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/core/allowlist.dart';
import 'package:paidcheck/core/rules_shape.dart';

Map<String, dynamic> _load(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

Map<String, dynamic> _notif({Object? status = 'VERIFIED', String pattern = r'(?i)received\s+Rs\s*(?<amount>\d+)'}) => {
      'version': 1,
      'packages': {
        'com.x': {
          'network': 'jazzcash',
          'rules': [
            {'id': 'r1', 'status': status, 'pattern': pattern},
          ],
        },
      },
    };

final _receipt = {
  'version': 1,
  'networks': {
    'jazzcash': {'detection_keywords': ['a'], 'tid_labels': ['b']},
  },
};

void main() {
  final shippedNotif = _load('assets/rules/notification_rules.json');
  final shippedReceipt = _load('assets/rules/receipt_rules.json');

  group('validateRuleShapes', () {
    test('the shipped rule files are valid', () {
      final r = validateRuleShapes(notification: shippedNotif, receipt: shippedReceipt);
      expect(r.isValid, isTrue, reason: r.errorMessage);
      expect(r.notificationPackagesCount, 6);
    });

    test('a well-formed minimal pair is valid', () {
      expect(validateRuleShapes(notification: _notif(), receipt: _receipt).isValid, isTrue);
    });

    test('VERIFIED is the only valid status (there are no placeholder rules)', () {
      for (final bad in [null, 'verified', 'DONE', 3, 'PLACEHOLDER']) {
        final r = validateRuleShapes(notification: _notif(status: bad), receipt: _receipt);
        expect(r.isValid, isFalse, reason: 'status=$bad');
        expect(r.errorMessage, contains('status'));
      }
    });

    test('a pattern that does not compile is rejected', () {
      final r = validateRuleShapes(
        notification: _notif(pattern: r'(?<amount>(unclosed'),
        receipt: _receipt,
      );
      expect(r.isValid, isFalse);
      expect(r.errorMessage, contains('compile'));
    });

    test('a pattern without an amount group is rejected', () {
      final r = validateRuleShapes(
        notification: _notif(pattern: r'received (?<name>\w+)'),
        receipt: _receipt,
      );
      expect(r.isValid, isFalse);
      expect(r.errorMessage, contains('amount'));
    });

    test('a reject rule needs no amount group, and an unknown action is refused', () {
      Map<String, dynamic> withRules(List<Map<String, Object?>> rules) => {
            'version': 1,
            'packages': {
              'com.x': {'network': 'jazzcash', 'rules': rules},
            },
          };
      final reject = {'id': 'out', 'status': 'VERIFIED', 'action': 'reject', 'pattern': r'(?i)successfully sent'};

      expect(validateRuleShapes(notification: withRules([reject]), receipt: _receipt).isValid, isTrue);
      final bad = validateRuleShapes(notification: withRules([{...reject, 'action': 'ignore'}]), receipt: _receipt);
      expect(bad.isValid, isFalse);
      expect(bad.errorMessage, contains('action'));
    });

    test('missing version / packages / rules / networks are rejected', () {
      expect(validateRuleShapes(notification: {}, receipt: _receipt).isValid, isFalse);
      expect(validateRuleShapes(notification: {'version': 1}, receipt: _receipt).isValid, isFalse);
      // No rules at all is fine (the generic extractor reads that package); no rules list is not.
      expect(validateRuleShapes(notification: {'version': 1, 'packages': {'a': {'network': 'n', 'rules': []}}}, receipt: _receipt).isValid, isTrue);
      expect(validateRuleShapes(notification: {'version': 1, 'packages': {'a': {'network': 'n'}}}, receipt: _receipt).isValid, isFalse);
      expect(validateRuleShapes(notification: _notif(), receipt: {'version': 1}).isValid, isFalse);
      expect(validateRuleShapes(notification: _notif(), receipt: {}).isValid, isFalse);
    });

    test('match lists must hold strings', () {
      final n = _notif();
      ((n['packages'] as Map)['com.x'] as Map)['rules'] = [
        {'id': 'r', 'status': 'VERIFIED', 'pattern': r'(?<amount>\d)', 'must_contain_any': [1, 2]},
      ];
      expect(validateRuleShapes(notification: n, receipt: _receipt).isValid, isFalse);
    });
  });

  group('allowlist comes from the rule file (single source of truth)', () {
    test('wallet packages are exactly the packages in notification_rules.json', () {
      final specs = walletPackagesOf(shippedNotif);
      expect(specs.map((s) => s.package).toSet(), (shippedNotif['packages'] as Map).keys.toSet());
      expect(specs.every((s) => s.network.isNotEmpty), isTrue);
    });

    test('only VERIFIED rules ship, and every supported wallet is listed whether or not it has one', () {
      final packages = shippedNotif['packages'] as Map<String, dynamic>;
      final ruleCounts = {
        for (final e in packages.entries) e.key: ((e.value as Map)['rules'] as List).length,
      };
      for (final e in packages.entries) {
        for (final r in (e.value as Map)['rules'] as List) {
          expect((r as Map)['status'], 'VERIFIED', reason: '${e.key} / ${r['id']}: no placeholder rules');
        }
      }
      expect(ruleCounts['com.techlogix.mobilinkcustomer'], greaterThan(0));
      expect(ruleCounts['com.nayapay.app'], greaterThan(0));
      for (final pkg in ['com.easypaisa.easypaisa', 'com.sadapay.app', 'com.meezan.mbl', 'com.hbl.android']) {
        expect(ruleCounts[pkg], 0, reason: '$pkg has no verified rule: the generic extractor reads it');
      }
      expect(walletPackagesOf(shippedNotif).map((s) => s.package).toSet(), packages.keys.toSet(),
          reason: 'all six are supported in every build');
    });

    test('setup enables every supported wallet by default, even with none detected; a choice rules installed apps only', () {
      WalletApp app(String pkg, {required bool installed}) =>
          WalletApp(package: pkg, network: 'jazzcash', name: pkg, initials: 'XX', installed: installed);
      final apps = [app('a', installed: true), app('b', installed: true), app('c', installed: false)];

      expect(packagesToEnable(apps), ['a', 'b', 'c'], reason: 'no choice made: all on');
      expect(packagesToEnable([app('a', installed: false), app('b', installed: false)]), ['a', 'b'],
          reason: 'emulator: nothing detected, still on');
      expect(packagesToEnable(apps, chosen: {'a'}), ['a', 'c'], reason: 'b switched off by the owner');
      expect(packagesToEnable(apps, chosen: {}), ['c'], reason: 'owner turned all installed apps off');
      expect(packagesToEnable(const []), isEmpty);
    });

    test('every shipped network has a display name; unknown rails fall back', () {
      for (final s in walletPackagesOf(shippedNotif)) {
        final (name, badge) = walletDisplay(s.network);
        expect(name, isNotEmpty);
        expect(badge.length, 2);
      }
      expect(walletDisplay('bank_ubl'), ('UBL', 'UB'));
    });

    test('compileRulePattern treats (?i) as an option', () {
      expect(compileRulePattern(r'(?i)RECEIVED').hasMatch('you received'), isTrue);
    });
  });
}
