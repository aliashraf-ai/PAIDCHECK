import 'dart:convert';

import 'package:flutter/services.dart';

import 'generic_extractor.dart';
import 'receipt_rules.dart';

/// Loads `assets/rules/receipt_rules.json` (PRD §8.3).
Future<ReceiptRules> loadReceiptRules() async {
  final json = jsonDecode(
    await rootBundle.loadString('assets/rules/receipt_rules.json'),
  ) as Map<String, dynamic>;
  return ReceiptRules.fromJson(json);
}

/// Loads `assets/rules/generic_rules.json`: the vocabulary of the generic
/// fallback extractor, shared with the native notification parser.
Future<GenericExtractor> loadGenericExtractor() async {
  final json = jsonDecode(
    await rootBundle.loadString('assets/rules/generic_rules.json'),
  ) as Map<String, dynamic>;
  return GenericExtractor(GenericRules.fromJson(json));
}
