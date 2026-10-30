import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/core/allowlist.dart';
import 'package:paidcheck/core/rules_shape.dart';

Map<String, dynamic> _load(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

Map<String, dynamic> _notif({Object? status = 'PLACEHOLDER', String pattern = r'(?i)received\s+Rs\s*(?<amount>\d+)'}) => {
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

    test('status must be PLACEHOLDER or VERIFIED', () {
      for (final bad in [null, 'verified', 'DONE', 3]) {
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

    test('missing version / packages / rules / networks are rejected', () {
      expect(validateRuleShapes(notification: {}, receipt: _receipt).isValid, isFalse);
      expect(validateRuleShapes(notification: {'version': 1}, receipt: _receipt).isValid, isFalse);
      expect(
        validateRuleShapes(notification: {'version': 1, 'packages': {'a': {'network': 'n', 'rules': []}}}, receipt: _receipt).isValid,
        isFalse,
      );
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

    test('release hides packages that only have PLACEHOLDER rules; debug shows all', () {
      final specs = walletPackagesOf(shippedNotif);
      expect(specs.every((s) => !s.hasVerifiedRule), isTrue, reason: 'all shipped rules are still PLACEHOLDER');
      expect(selectableWalletPackages(specs, release: true), isEmpty);
      expect(selectableWalletPackages(specs, release: false), hasLength(specs.length));
    });

    test('a verified package is shown in release', () {
      final n = _notif(status: 'VERIFIED');
      final specs = walletPackagesOf(n);
      expect(selectableWalletPackages(specs, release: true).single.package, 'com.x');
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
