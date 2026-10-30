/// Wallet / bank apps PaidCheck can listen to (PRD 7.2).
///
/// The package IDs come from `assets/rules/notification_rules.json`, the same
/// file the Kotlin listener reads, so there is exactly one allowlist. Only
/// display names live here.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'rules_shape.dart';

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

/// Display name and two-letter badge per network id.
const _display = <String, (String, String)>{
  'jazzcash': ('JazzCash', 'JC'),
  'easypaisa': ('Easypaisa', 'EP'),
  'sadapay': ('SadaPay', 'SP'),
  'nayapay': ('NayaPay', 'NP'),
  'bank_meezan': ('Meezan Bank', 'MB'),
  'bank_hbl': ('HBL Mobile', 'HB'),
};

/// Name and badge for a network, with a sensible fallback for new rails.
(String, String) walletDisplay(String network) {
  final known = _display[network];
  if (known != null) return known;
  final name = network.replaceFirst('bank_', '').toUpperCase();
  return (name, name.length >= 2 ? name.substring(0, 2) : name);
}

/// Packages shown to the owner. Release builds hide packages whose rules are
/// all `PLACEHOLDER` (PRD 7.3 release gate); debug builds show everything.
List<WalletPackageSpec> selectableWalletPackages(
  List<WalletPackageSpec> all, {
  required bool release,
}) =>
    release ? all.where((s) => s.hasVerifiedRule).toList() : all;

/// What to switch on when setup finishes. With no choice made, every
/// supported wallet is on, so a payment is never dropped just because the
/// wallet was not installed yet (or could not be detected, as on an emulator).
/// After the owner has chosen, their choice rules the installed apps; the
/// not-installed ones have no switch to flip, so they stay on.
List<String> packagesToEnable(List<WalletApp> apps, {Set<String>? chosen}) => [
      for (final a in apps)
        if (chosen == null || !a.installed || chosen.contains(a.package)) a.package,
    ];

/// Allowlist apps with their installed flag, ready for the wallet-apps screens.
/// [installedPackages] says which of them are on this phone.
Future<List<WalletApp>> loadWalletApps({
  required Future<Set<String>> Function() installedPackages,
}) async {
  List<WalletPackageSpec> specs;
  try {
    final rules = jsonDecode(
      await rootBundle.loadString('assets/rules/notification_rules.json'),
    ) as Map<String, dynamic>;
    specs = selectableWalletPackages(
      walletPackagesOf(rules),
      release: kReleaseMode,
    );
  } catch (_) {
    return const [];
  }

  var installed = <String>{};
  try {
    installed = await installedPackages();
  } catch (_) {}

  return [
    for (final s in specs)
      WalletApp(
        package: s.package,
        network: s.network,
        name: walletDisplay(s.network).$1,
        initials: walletDisplay(s.network).$2,
        installed: installed.contains(s.package),
      ),
  ];
}
