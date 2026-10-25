import 'enums.dart';

/// Fields read from a buyer's screenshot (§8.3). Every field is nullable:
/// the extractor never guesses.
class ReceiptFields {
  /// Detected rail, or null when the screenshot didn't identify one.
  final PaymentNetwork? network;

  /// Normalised transaction ID (§6.7).
  final String? tid;
  final int? amountPaisa;

  /// Normalised payer name (§6.7).
  final String? payerName;
  final String? payerDigits;

  /// UTC epoch milliseconds of the time printed on the screenshot.
  final int? receiptTime;

  const ReceiptFields({
    this.network,
    this.tid,
    this.amountPaisa,
    this.payerName,
    this.payerDigits,
    this.receiptTime,
  });

  /// Copies with replaced values; pass a closure to set a field to null.
  ReceiptFields copyWith({
    PaymentNetwork? Function()? network,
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
  bool operator ==(Object other) =>
      other is ReceiptFields &&
      other.network == network &&
      other.tid == tid &&
      other.amountPaisa == amountPaisa &&
      other.payerName == payerName &&
      other.payerDigits == payerDigits &&
      other.receiptTime == receiptTime;

  @override
  int get hashCode =>
      Object.hash(network, tid, amountPaisa, payerName, payerDigits, receiptTime);

  // Deliberately no field values here: receipt data is payment data and must
  // not leak into logs through an accidental `print(fields)` (§12.3).
  @override
  String toString() => 'ReceiptFields(redacted)';
}
