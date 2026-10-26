import '../money.dart';
import '../names.dart';
import 'enums.dart';

/// A payment about to enter the ledger: parsed, normalised and keyed for
/// de-duplication (PRD §6.1, §7.4). Built from the native inbox row.
class PaymentDraft {
  final String sourcePackage;
  final PaymentNetwork network;
  final int amountPaisa;
  final String? transactionId;
  final String? senderName;
  final String? senderDigits;
  final int receivedAt;
  final int ingestedAt;

  /// `package|tid` when a TID is present, else `package|amount|name|postTime`.
  final String dedupeKey;

  const PaymentDraft._({
    required this.sourcePackage,
    required this.network,
    required this.amountPaisa,
    required this.transactionId,
    required this.senderName,
    required this.senderDigits,
    required this.receivedAt,
    required this.ingestedAt,
    required this.dedupeKey,
  });

  /// Returns null when the amount is missing, malformed or not positive:
  /// a credit without a usable amount is not a payment and nothing is stored.
  static PaymentDraft? fromNotification({
    required String sourcePackage,
    required String network,
    required String amountRaw,
    String? transactionId,
    String? senderName,
    String? senderDigits,
    required int receivedAt,
    required int now,
  }) {
    final amount = parseAmountToPaisa(amountRaw);
    if (amount == null || amount <= 0) return null;

    final tid = normaliseTid(transactionId);
    final name = normaliseName(senderName);

    return PaymentDraft._(
      sourcePackage: sourcePackage,
      network: PaymentNetwork.fromString(network),
      amountPaisa: amount,
      transactionId: tid,
      senderName: name,
      senderDigits: normaliseDigits(senderDigits),
      receivedAt: receivedAt,
      ingestedAt: now,
      dedupeKey: tid != null
          ? '$sourcePackage|$tid'
          : '$sourcePackage|$amount|${name ?? ''}|$receivedAt',
    );
  }

  @override
  String toString() => 'PaymentDraft(redacted)';
}
