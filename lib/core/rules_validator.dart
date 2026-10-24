import 'dart:convert';
import 'package:flutter/services.dart';

/// Result of validating rules files.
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
}

/// Validates rule files shape on startup (§16 M1 item 6).
class RulesValidator {
  static Future<RulesValidationResult> validateRules() async {
    try {
      // 1. Validate notification_rules.json (§7.3)
      final notifJsonStr =
          await rootBundle.loadString('assets/rules/notification_rules.json');
      final notifMap = jsonDecode(notifJsonStr) as Map<String, dynamic>;

      if (notifMap['version'] is! int) {
        return const RulesValidationResult(
          isValid: false,
          errorMessage: 'notification_rules.json missing integer version',
        );
      }

      final packages = notifMap['packages'] as Map<String, dynamic>?;
      if (packages == null || packages.isEmpty) {
        return const RulesValidationResult(
          isValid: false,
          errorMessage: 'notification_rules.json packages missing or empty',
        );
      }

      for (final entry in packages.entries) {
        final pkgData = entry.value as Map<String, dynamic>?;
        if (pkgData == null) {
          return RulesValidationResult(
            isValid: false,
            errorMessage: 'Package ${entry.key} data is invalid',
          );
        }
        if (pkgData['network'] is! String) {
          return RulesValidationResult(
            isValid: false,
            errorMessage: 'Package ${entry.key} missing network string',
          );
        }
        final rulesList = pkgData['rules'] as List<dynamic>?;
        if (rulesList == null || rulesList.isEmpty) {
          return RulesValidationResult(
            isValid: false,
            errorMessage: 'Package ${entry.key} missing rules list',
          );
        }
        for (final rule in rulesList) {
          final ruleMap = rule as Map<String, dynamic>;
          if (ruleMap['id'] is! String || ruleMap['pattern'] is! String) {
            return RulesValidationResult(
              isValid: false,
              errorMessage: 'Package ${entry.key} has rule without id or pattern',
            );
          }
        }
      }

      // 2. Validate receipt_rules.json (§8.3)
      final receiptJsonStr =
          await rootBundle.loadString('assets/rules/receipt_rules.json');
      final receiptMap = jsonDecode(receiptJsonStr) as Map<String, dynamic>;

      if (receiptMap['version'] is! int) {
        return const RulesValidationResult(
          isValid: false,
          errorMessage: 'receipt_rules.json missing integer version',
        );
      }

      final networks = receiptMap['networks'] as Map<String, dynamic>?;
      if (networks == null || networks.isEmpty) {
        return const RulesValidationResult(
          isValid: false,
          errorMessage: 'receipt_rules.json networks missing or empty',
        );
      }

      for (final entry in networks.entries) {
        final netData = entry.value as Map<String, dynamic>?;
        if (netData == null) {
          return RulesValidationResult(
            isValid: false,
            errorMessage: 'Network ${entry.key} data is invalid',
          );
        }
        if (netData['detection_keywords'] is! List ||
            netData['tid_labels'] is! List) {
          return RulesValidationResult(
            isValid: false,
            errorMessage:
                'Network ${entry.key} missing detection_keywords or tid_labels',
          );
        }
      }

      return RulesValidationResult(
        isValid: true,
        notificationPackagesCount: packages.length,
        receiptNetworksCount: networks.length,
      );
    } catch (e) {
      return RulesValidationResult(
        isValid: false,
        errorMessage: e.toString(),
      );
    }
  }
}
