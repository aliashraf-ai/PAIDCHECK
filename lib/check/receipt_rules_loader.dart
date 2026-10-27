import 'dart:convert';

import 'package:flutter/services.dart';

import 'receipt_rules.dart';

/// Loads `assets/rules/receipt_rules.json` (PRD §8.3).
Future<ReceiptRules> loadReceiptRules() async {
  final json = jsonDecode(
    await rootBundle.loadString('assets/rules/receipt_rules.json'),
  ) as Map<String, dynamic>;
  return ReceiptRules.fromJson(json);
}
