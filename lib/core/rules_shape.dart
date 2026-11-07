/// Shape checks for the two rule files (PRD 7.3, 8.3). Pure: takes decoded
/// JSON, so it is testable without assets or Flutter.
library;

/// The only `status` a rule may have. A rule that is not verified does not exist:
/// notifications are read by VERIFIED rules and the generic extractor, nothing else.
const ruleStatusVerified = 'VERIFIED';

/// Allowed `action` values on a rule. `credit` (the default) reads a payment;
/// `reject` recognises a notification that is not one, such as an outgoing payment.
const ruleActionCredit = 'credit';
const ruleActionReject = 'reject';

/// Result of validating the rule files.
class RulesValidationResult {
  final bool isValid;
  final int notificationPackagesCount;
  final int receiptNetworksCount;
  final String? errorMessage;

  const RulesValidationResult({
    required this.isValid,
    this.notificationPackagesCount = 0,
    this.receiptNetworksCount = 0,
    this.errorMessage,
  });

  const RulesValidationResult.invalid(String message)
      : isValid = false,
        notificationPackagesCount = 0,
        receiptNetworksCount = 0,
        errorMessage = message;
}

/// A wallet/bank package named by the notification rules.
class WalletPackageSpec {
  final String package;
  final String network;

  const WalletPackageSpec({required this.package, required this.network});
}

/// Compiles a rule pattern the way both runtimes do: `(?i)` is an option, not
/// part of the pattern.
RegExp compileRulePattern(String pattern) =>
    RegExp(pattern.replaceFirst('(?i)', ''), caseSensitive: false);

/// Reads the wallet packages out of decoded `notification_rules.json`.
/// This is the single source of the allowlist; Kotlin reads the same file.
List<WalletPackageSpec> walletPackagesOf(Map<String, dynamic> notificationRules) {
  final packages = notificationRules['packages'];
  if (packages is! Map) return const [];
  final result = <WalletPackageSpec>[];
  for (final e in packages.entries) {
    final data = e.value;
    if (data is! Map) continue;
    result.add(WalletPackageSpec(
      package: e.key as String,
      network: data['network'] is String ? data['network'] as String : 'unknown',
    ));
  }
  return result;
}

/// Validates both decoded rule files. Returns the first problem found.
RulesValidationResult validateRuleShapes({
  required Map<String, dynamic> notification,
  required Map<String, dynamic> receipt,
}) {
  if (notification['version'] is! int) {
    return const RulesValidationResult.invalid(
        'notification_rules.json missing integer version');
  }
  final packages = notification['packages'];
  if (packages is! Map || packages.isEmpty) {
    return const RulesValidationResult.invalid(
        'notification_rules.json packages missing or empty');
  }

  for (final entry in packages.entries) {
    final name = entry.key;
    final data = entry.value;
    if (data is! Map) {
      return RulesValidationResult.invalid('Package $name data is invalid');
    }
    if (data['network'] is! String) {
      return RulesValidationResult.invalid('Package $name missing network string');
    }
    final rules = data['rules'];
    // An empty list is fine: the package is read by the generic extractor alone.
    if (rules is! List) {
      return RulesValidationResult.invalid('Package $name missing rules list');
    }
    for (final rule in rules) {
      final problem = _ruleProblem(rule);
      if (problem != null) {
        return RulesValidationResult.invalid('Package $name: $problem');
      }
    }
  }

  if (receipt['version'] is! int) {
    return const RulesValidationResult.invalid(
        'receipt_rules.json missing integer version');
  }
  final networks = receipt['networks'];
  if (networks is! Map || networks.isEmpty) {
    return const RulesValidationResult.invalid(
        'receipt_rules.json networks missing or empty');
  }
  for (final entry in networks.entries) {
    final data = entry.value;
    if (data is! Map) {
      return RulesValidationResult.invalid('Network ${entry.key} data is invalid');
    }
    if (data['detection_keywords'] is! List || data['tid_labels'] is! List) {
      return RulesValidationResult.invalid(
          'Network ${entry.key} missing detection_keywords or tid_labels');
    }
  }

  return RulesValidationResult(
    isValid: true,
    notificationPackagesCount: packages.length,
    receiptNetworksCount: networks.length,
  );
}

String? _ruleProblem(Object? rule) {
  if (rule is! Map) return 'rule is not an object';
  if (rule['id'] is! String) return 'rule without id';
  final id = rule['id'];
  if (rule['pattern'] is! String) return 'rule $id without pattern';

  final status = rule['status'];
  if (status != ruleStatusVerified) {
    return 'rule $id status must be $ruleStatusVerified';
  }
  for (final key in const ['must_contain_any', 'must_not_contain_any']) {
    final v = rule[key];
    if (v != null && (v is! List || v.any((s) => s is! String))) {
      return 'rule $id $key must be a list of strings';
    }
  }

  final pattern = rule['pattern'] as String;
  try {
    compileRulePattern(pattern);
  } catch (_) {
    return 'rule $id pattern does not compile';
  }
  final action = rule['action'] ?? ruleActionCredit;
  if (action != ruleActionCredit && action != ruleActionReject) {
    return 'rule $id action must be $ruleActionCredit or $ruleActionReject';
  }
  // `amount` is required: a credit without an amount is not a payment (PRD 7.3).
  // A reject rule reads nothing, so it has no groups.
  if (action == ruleActionCredit && !pattern.contains('(?<amount>')) {
    return 'rule $id pattern has no amount group';
  }
  return null;
}
