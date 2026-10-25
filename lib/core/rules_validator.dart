import 'dart:convert';

import 'package:flutter/services.dart';

import 'rules_shape.dart';

export 'rules_shape.dart' show RulesValidationResult;

/// Loads both rule files from the asset bundle and checks their shape on
/// startup (PRD 16 M1 item 6). The checks themselves are pure and live in
/// `rules_shape.dart`.
class RulesValidator {
  static Future<RulesValidationResult> validateRules() async {
    try {
      final notification = jsonDecode(
        await rootBundle.loadString('assets/rules/notification_rules.json'),
      ) as Map<String, dynamic>;
      final receipt = jsonDecode(
        await rootBundle.loadString('assets/rules/receipt_rules.json'),
      ) as Map<String, dynamic>;
      return validateRuleShapes(notification: notification, receipt: receipt);
    } catch (e) {
      return RulesValidationResult.invalid(e.toString());
    }
  }
}
