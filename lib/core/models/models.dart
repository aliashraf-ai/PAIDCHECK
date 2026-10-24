/// Domain models for PaidCheck.
///
/// These are immutable value objects used across the app.
/// DB row types are in tables.dart (drift-generated);
/// these models are for the matcher and business logic layer.
library;

/// Fields extracted from a receipt screenshot (§8.3).
///
/// Every field is nullable; never guess.
class ReceiptFields {
  final String? network;
  final String? tid;
  final int? amountPaisa;
  final String? payerName;
  final String? payerDigits;
  final int? receiptTime;

  const ReceiptFields({
    this.network,
    this.tid,
    this.amountPaisa,
    this.payerName,
    this.payerDigits,
    this.receiptTime,
  });

  ReceiptFields copyWith({
    String? Function()? network,
    String? Function()? tid,
    int? Function()? amountPaisa,
    String? Function()? payerName,
    String? Function()? payerDigits,
    int? Function()? receiptTime,
  }) {
    return ReceiptFields(
      network: network != null ? network() : this.network,
      tid: tid != null ? tid() : this.tid,
      amountPaisa: amountPaisa != null ? amountPaisa() : this.amountPaisa,
      payerName: payerName != null ? payerName() : this.payerName,
      payerDigits: payerDigits != null ? payerDigits() : this.payerDigits,
      receiptTime: receiptTime != null ? receiptTime() : this.receiptTime,
    );
  }

  @override
  String toString() =>
      'ReceiptFields(network: $network, tid: $tid, amount: $amountPaisa, '
      'payerName: $payerName, payerDigits: $payerDigits, time: $receiptTime)';
}

/// Ledger payment for matcher input (§9.2).
///
/// Lightweight projection of ledger_payments row.
class LedgerPayment {
  final int id;
  final String sourcePackage;
  final String network;
  final int amountPaisa;
  final String? transactionId;
  final String? senderName;
  final String? senderDigits;
  final int receivedAt;
  final String status;
  final int? claimedByCheckId;

  const LedgerPayment({
    required this.id,
    required this.sourcePackage,
    required this.network,
    required this.amountPaisa,
    this.transactionId,
    this.senderName,
    this.senderDigits,
    required this.receivedAt,
    required this.status,
    this.claimedByCheckId,
  });
}

/// Used receipt record for matcher input (§9.2).
class UsedReceipt {
  final String receiptTid;
  final int checkId;
  final String source;
  final int usedAt;

  const UsedReceipt({
    required this.receiptTid,
    required this.checkId,
    required this.source,
    required this.usedAt,
  });
}

/// Prior check summary for matcher input (§9.2).
class CheckSummary {
  final int id;
  final String imageSha256;
  final String status;
  final String verdict;
  final int? matchedPaymentId;

  const CheckSummary({
    required this.id,
    required this.imageSha256,
    required this.status,
    required this.verdict,
    this.matchedPaymentId,
  });
}

/// Settings for the matcher (§9.2, §11).
class MatcherSettings {
  /// Amount above which hold_dispatch applies (in paisa).
  final int ceilingPaisa;

  /// Composite match window (in milliseconds).
  final int windowMs;

  /// Lookback period for "predates ledger" (in milliseconds).
  final int lookbackMs;

  const MatcherSettings({
    required this.ceilingPaisa,
    required this.windowMs,
    required this.lookbackMs,
  });

  /// Default settings (§11).
  factory MatcherSettings.defaults() => const MatcherSettings(
        ceilingPaisa: 500000, // Rs 5,000
        windowMs: 15 * 60 * 1000, // 15 minutes
        lookbackMs: 7 * 24 * 60 * 60 * 1000, // 7 days
      );
}
