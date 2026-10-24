/// Wallet / bank apps PaidCheck can listen to (PRD 7.2). Package IDs must
/// match `ParserRules.ALLOWLIST_PACKAGES` on the Kotlin side.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../bridge/paidcheck_channel.dart';

class WalletApp {
  final String package;
  final String network;
  final String name;
  final String initials;
  final bool installed;

  const WalletApp({
    required this.package,
    required this.network,
    required this.name,
    required this.initials,
    required this.installed,
  });
}

const _catalog = [
  ('com.techlogix.mobilinkcustomer', 'jazzcash', 'JazzCash', 'JC'),
  ('com.easypaisa.easypaisa', 'easypaisa', 'Easypaisa', 'EP'),
  ('com.sadapay.app', 'sadapay', 'SadaPay', 'SP'),
  ('com.nayapay.app', 'nayapay', 'NayaPay', 'NP'),
  ('com.meezan.mbl', 'bank_meezan', 'Meezan Bank', 'MB'),
  ('com.hbl.android', 'bank_hbl', 'HBL Mobile', 'HB'),
];

/// Packages whose rules are all `PLACEHOLDER` are hidden in release builds
/// (PRD 7.3 release gate); debug builds show everything.
Future<Set<String>> _supportedPackages() async {
  if (!kReleaseMode) return _catalog.map((c) => c.$1).toSet();
  try {
    final raw = await rootBundle.loadString('assets/rules/notification_rules.json');
    final packages =
        (jsonDecode(raw) as Map<String, dynamic>)['packages'] as Map<String, dynamic>;
    return {
      for (final e in packages.entries)
        if (((e.value as Map)['rules'] as List)
            .any((r) => (r as Map)['status'] != 'PLACEHOLDER'))
          e.key,
    };
  } catch (_) {
    return {};
  }
}

/// Allowlist apps with their installed flag, ready for the wallet-apps screens.
Future<List<WalletApp>> loadWalletApps() async {
  final supported = await _supportedPackages();
  var installed = <String>{};
  try {
    installed = (await PaidCheckBridge.installedPackages())
        .map((m) => m['package'] ?? '')
        .toSet();
  } catch (_) {}

  return [
    for (final c in _catalog)
      if (supported.contains(c.$1))
        WalletApp(
          package: c.$1,
          network: c.$2,
          name: c.$3,
          initials: c.$4,
          installed: installed.contains(c.$1),
        ),
  ];
}
