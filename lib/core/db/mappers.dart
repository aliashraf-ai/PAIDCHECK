/// Row <-> domain mapping. The only place that knows both shapes.
library;

import 'dart:convert';

import '../models/models.dart';
import 'database.dart';

LedgerPayment paymentFromRow(LedgerPaymentRow r) => LedgerPayment(
      id: r.id,
      sourcePackage: r.sourcePackage,
      network: r.network,
      amountPaisa: r.amountPaisa,
      transactionId: r.transactionId,
      senderName: r.senderName,
      senderDigits: r.senderDigits,
      receivedAt: r.receivedAt,
      status: r.status,
      claimedByCheckId: r.claimedByCheckId,
    );

ScreenshotCheck checkFromRow(ScreenshotCheckRow r) => ScreenshotCheck(
      id: r.id,
      createdAt: r.createdAt,
      parentCheckId: r.parentCheckId,
      counted: r.counted,
      imageSha256: r.imageSha256,
      receiptNetwork: r.receiptNetwork,
      receiptTid: r.receiptTid,
      receiptAmountPaisa: r.receiptAmountPaisa,
      receiptPayerName: r.receiptPayerName,
      receiptPayerDigits: r.receiptPayerDigits,
      receiptTime: r.receiptTime,
      fieldsEdited: r.fieldsEdited,
      verdict: r.verdict,
      verdictReason: VerdictReason.fromString(r.verdictReason),
      holdDispatch: r.holdDispatch,
      matchedPaymentId: r.matchedPaymentId,
      candidatePaymentIds: decodeIds(r.candidatePaymentIds),
      status: r.status,
      orderNote: r.orderNote,
      lastEvaluatedAt: r.lastEvaluatedAt,
    );

UsedReceipt usedReceiptFromRow(UsedReceiptRow r) => UsedReceipt(
      receiptTid: r.receiptTid,
      checkId: r.checkId,
      source: r.source,
      usedAt: r.usedAt,
    );

Conflict conflictFromRow(ConflictRow r) => Conflict(
      id: r.id,
      paymentId: r.paymentId,
      checkAId: r.checkAId,
      checkBId: r.checkBId,
      createdAt: r.createdAt,
      resolvedAt: r.resolvedAt,
      resolution: r.resolution,
    );

/// `candidate_payment_ids` is a JSON array (§6.2). Bad data reads as empty:
/// no candidates is the conservative reading.
List<int> decodeIds(String? json) {
  if (json == null || json.isEmpty) return const [];
  try {
    return (jsonDecode(json) as List).whereType<int>().toList();
  } catch (_) {
    return const [];
  }
}

String? encodeIds(List<int> ids) => ids.isEmpty ? null : jsonEncode(ids);
