import 'enums.dart';

/// A TID that can no longer back a new order (§6.3).
class UsedReceipt {
  final String receiptTid;
  final int checkId;
  final UsedReceiptSource source;

  /// Shown as "original order time".
  final int usedAt;

  const UsedReceipt({
    required this.receiptTid,
    required this.checkId,
    required this.source,
    required this.usedAt,
  });
}

/// What the matcher needs to know about earlier checks (§9.2): the image hash
/// for reuse detection, and the status for claimant lookups.
class CheckSummary {
  final int id;
  final String imageSha256;
  final CheckStatus status;
  final VerdictCode verdict;
  final int? matchedPaymentId;

  const CheckSummary({
    required this.id,
    required this.imageSha256,
    required this.status,
    required this.verdict,
    this.matchedPaymentId,
  });
}

/// A screenshot check as stored (§6.2). The image itself is never kept, only
/// its hash and the extracted fields.
class ScreenshotCheck {
  final int id;
  final int createdAt;

  /// Set when this check was created by editing an earlier one (§8.4).
  final int? parentCheckId;

  /// True if it used a free check (false for Pro and for rechecks).
  final bool counted;
  final String imageSha256;
  final String? receiptNetwork;
  final String? receiptTid;
  final int? receiptAmountPaisa;
  final String? receiptPayerName;
  final String? receiptPayerDigits;
  final int? receiptTime;
  final bool fieldsEdited;
  final VerdictCode verdict;
  final VerdictReason? verdictReason;
  final bool holdDispatch;
  final int? matchedPaymentId;
  final List<int> candidatePaymentIds;
  final CheckStatus status;
  final String? orderNote;
  final int lastEvaluatedAt;

  const ScreenshotCheck({
    required this.id,
    required this.createdAt,
    this.parentCheckId,
    this.counted = false,
    required this.imageSha256,
    this.receiptNetwork,
    this.receiptTid,
    this.receiptAmountPaisa,
    this.receiptPayerName,
    this.receiptPayerDigits,
    this.receiptTime,
    this.fieldsEdited = false,
    required this.verdict,
    this.verdictReason,
    this.holdDispatch = false,
    this.matchedPaymentId,
    this.candidatePaymentIds = const [],
    this.status = CheckStatus.open,
    this.orderNote,
    required this.lastEvaluatedAt,
  });

  CheckSummary toSummary() => CheckSummary(
        id: id,
        imageSha256: imageSha256,
        status: status,
        verdict: verdict,
        matchedPaymentId: matchedPaymentId,
      );

  @override
  String toString() => 'ScreenshotCheck(#$id, redacted)';
}
