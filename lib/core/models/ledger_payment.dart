import 'enums.dart';

/// One incoming payment recorded from a wallet/bank notification (§6.1).
///
/// Holds only amount, transaction ID, sender and time. A balance or the raw
/// notification text has no place to live here, by design.
class LedgerPayment {
  final int id;
  final String sourcePackage;
  final PaymentNetwork network;
  final int amountPaisa;

  /// Normalised TID (§6.7); null if the notification had none.
  final String? transactionId;

  /// Normalised sender name (§6.7).
  final String? senderName;
  final String? senderDigits;

  /// `StatusBarNotification.postTime`, UTC epoch ms.
  final int receivedAt;
  final PaymentStatus status;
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
    this.status = PaymentStatus.unclaimed,
    this.claimedByCheckId,
  });

  LedgerPayment copyWith({
    PaymentStatus? status,
    int? Function()? claimedByCheckId,
  }) {
    return LedgerPayment(
      id: id,
      sourcePackage: sourcePackage,
      network: network,
      amountPaisa: amountPaisa,
      transactionId: transactionId,
      senderName: senderName,
      senderDigits: senderDigits,
      receivedAt: receivedAt,
      status: status ?? this.status,
      claimedByCheckId:
          claimedByCheckId != null ? claimedByCheckId() : this.claimedByCheckId,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is LedgerPayment &&
      other.id == id &&
      other.sourcePackage == sourcePackage &&
      other.network == network &&
      other.amountPaisa == amountPaisa &&
      other.transactionId == transactionId &&
      other.senderName == senderName &&
      other.senderDigits == senderDigits &&
      other.receivedAt == receivedAt &&
      other.status == status &&
      other.claimedByCheckId == claimedByCheckId;

  @override
  int get hashCode => Object.hash(id, sourcePackage, network, amountPaisa,
      transactionId, senderName, senderDigits, receivedAt, status, claimedByCheckId);

  @override
  String toString() => 'LedgerPayment(#$id, redacted)';
}
