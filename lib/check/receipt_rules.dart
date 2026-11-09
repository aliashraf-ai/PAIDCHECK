/// Receipt extraction rules (PRD §8.3), parsed from `receipt_rules.json`.
///
/// Pure: takes decoded JSON. Loading the asset is `receipt_rules_loader.dart`.
/// Real wallet/bank formats arrive as edits to the JSON, never as code.
library;

import '../core/models/models.dart';

/// Labels and formats for one network.
class NetworkRules {
  final PaymentNetwork network;
  final List<String> detectionKeywords;
  final List<String> tidLabels;
  final List<String> amountLabels;
  final List<String> payerNameLabels;

  /// Labels that name the paying account itself ("Source Acc. Title"). A name read after one of these
  /// wins over a name read after a looser label ("From", "Sender") that disagrees with it.
  final List<String> payerNamePrimaryLabels;
  final List<String> payerDigitsLabels;
  final List<String> dateFormats;

  /// Optional: what a transaction ID looks like on this network. When absent
  /// the extractor accepts any 6+ character letters/digits token containing a
  /// digit.
  final RegExp? tidPattern;

  /// False while the rules are still `PLACEHOLDER`.
  final bool verified;

  const NetworkRules({
    required this.network,
    required this.detectionKeywords,
    required this.tidLabels,
    required this.amountLabels,
    required this.payerNameLabels,
    this.payerNamePrimaryLabels = const [],
    required this.payerDigitsLabels,
    required this.dateFormats,
    this.tidPattern,
    this.verified = false,
  });

  /// [common] holds labels every network accepts (`common_labels` in the JSON),
  /// added after the network's own.
  factory NetworkRules.fromJson(
    String id,
    Map<String, dynamic> json, {
    Map<String, dynamic> common = const {},
  }) {
    List<String> list(String key) => {
      ...?(json[key] as List?)?.whereType<String>(),
      ...?(common[key] as List?)?.whereType<String>(),
    }.toList();
    final pattern = json['tid_pattern'];
    return NetworkRules(
      network: PaymentNetwork.fromString(id),
      detectionKeywords: list('detection_keywords'),
      tidLabels: list('tid_labels'),
      amountLabels: list('amount_labels'),
      payerNameLabels: list('payer_name_labels'),
      payerNamePrimaryLabels: list('payer_name_primary_labels'),
      payerDigitsLabels: list('payer_digits_labels'),
      dateFormats: list('date_formats'),
      tidPattern: pattern is String ? RegExp(pattern) : null,
      verified: json['status'] == 'VERIFIED',
    );
  }
}

class ReceiptRules {
  final List<NetworkRules> networks;

  /// Lines containing any of these are never read for values: a balance
  /// shown on a receipt must not be mistaken for the amount (PRD §12.1).
  static const ignoreKeywords = ['balance', 'avl bal', 'available'];

  const ReceiptRules(this.networks);

  factory ReceiptRules.fromJson(Map<String, dynamic> json) {
    final nets = json['networks'];
    if (nets is! Map) return const ReceiptRules([]);
    final common = json['common_labels'];
    return ReceiptRules([
      for (final e in nets.entries)
        if (e.value is Map)
          NetworkRules.fromJson(
            e.key as String,
            Map<String, dynamic>.from(e.value as Map),
            common: common is Map ? Map<String, dynamic>.from(common) : const {},
          ),
    ]);
  }

  NetworkRules? forNetwork(PaymentNetwork n) {
    for (final r in networks) {
      if (r.network == n) return r;
    }
    return null;
  }
}
