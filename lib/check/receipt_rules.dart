/// Receipt rules loader (§8.3).
///
/// Loads and parses receipt_rules.json for the receipt extractor.
/// Implementation deferred to M4.
library;

import 'dart:convert';
import 'package:flutter/services.dart';

/// Receipt extraction rules loaded from assets/rules/receipt_rules.json.
class ReceiptRules {
  Map<String, dynamic>? _rules;

  /// Load rules from the asset bundle.
  Future<void> load() async {
    final jsonStr = await rootBundle.loadString('assets/rules/receipt_rules.json');
    _rules = jsonDecode(jsonStr) as Map<String, dynamic>;
  }

  /// Get rules for a specific network.
  Map<String, dynamic>? getRulesForNetwork(String network) {
    if (_rules == null) return null;
    final networks = _rules!['networks'] as Map<String, dynamic>?;
    return networks?[network] as Map<String, dynamic>?;
  }

  /// Get all network detection keywords for auto-detection.
  Map<String, List<String>> getAllDetectionKeywords() {
    if (_rules == null) return {};
    final networks = _rules!['networks'] as Map<String, dynamic>?;
    if (networks == null) return {};

    final result = <String, List<String>>{};
    for (final entry in networks.entries) {
      final rules = entry.value as Map<String, dynamic>;
      final keywords = (rules['detection_keywords'] as List<dynamic>?)
          ?.cast<String>() ?? [];
      result[entry.key] = keywords;
    }
    return result;
  }
}
