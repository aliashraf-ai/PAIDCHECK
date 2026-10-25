/// Shape checks for the two rule files (PRD 7.3, 8.3). Pure: takes decoded
/// JSON, so it is testable without assets or Flutter.
library;

/// Allowed `status` values on a rule.
const ruleStatusPlaceholder = 'PLACEHOLDER';
const ruleStatusVerified = 'VERIFIED';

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

  /// False while every rule is still `PLACEHOLDER` (release gate, PRD 7.3).
  final bool hasVerifiedRule;

  const WalletPackageSpec({
    required this.package,
    required this.network,
    required this.hasVerifiedRule,
  });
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
    final rules = data['rules'];
    result.add(WalletPackageSpec(
      package: e.key as String,
      network: data['network'] is String ? data['network'] as String : 'unknown',
      hasVerifiedRule: rules is List &&
          rules.any((r) => r is Map && r['status'] == ruleStatusVerified),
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
    if (rules is! List || rules.isEmpty) {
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
  if (status != ruleStatusPlaceholder && status != ruleStatusVerified) {
    return 'rule $id status must be $ruleStatusPlaceholder or $ruleStatusVerified';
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
  // `amount` is required: a credit without an amount is not a payment (PRD 7.3).
  if (!pattern.contains('(?<amount>')) return 'rule $id pattern has no amount group';
  return null;
}
