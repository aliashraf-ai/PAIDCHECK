/// Plain view data the screens render. Built from DB rows by the app, or by
/// the debug gallery from sample values.
library;

import '../core/models/models.dart';

VerdictCode verdictStateOf(VerdictCode c) => switch (c) {
  VerdictCode.verifiedMatch => VerdictCode.verifiedMatch,
  VerdictCode.likelyMatch => VerdictCode.likelyMatch,
  VerdictCode.multipleCandidates => VerdictCode.multipleCandidates,
  VerdictCode.receiptAlreadyFulfilled => VerdictCode.receiptAlreadyFulfilled,
  VerdictCode.conflictAlreadyClaimed => VerdictCode.conflictAlreadyClaimed,
  VerdictCode.predatesLedger => VerdictCode.predatesLedger,
  VerdictCode.noPaymentFound => VerdictCode.noPaymentFound,
};

/// One row in History (§10.2 item 8).
class CheckView {
  final int id;
  final int createdAt;
  final VerdictCode verdict;
  final CheckStatus status;
  final String? name;
  final int? amountPaisa;
  final String? tid;
  final String? network;
  final String? orderNote;
  final bool edited;
  final VerdictReason? reason;

  /// Set when the check ended as "Marked used" rather than a confirmed order.
  final bool markedUsed;

  /// When the verdict or status last changed (`last_evaluated_at`).
  final int evaluatedAt;

  const CheckView({
    this.evaluatedAt = 0,
    required this.id,
    required this.createdAt,
    required this.verdict,
    required this.status,
    this.name,
    this.amountPaisa,
    this.tid,
    this.network,
    this.orderNote,
    this.edited = false,
    this.reason,
    this.markedUsed = false,
  });

  factory CheckView.fromCheck(ScreenshotCheck c) => CheckView(
    id: c.id,
    createdAt: c.createdAt,
    verdict: c.verdict,
    status: c.status,
    name: c.receiptPayerName,
    amountPaisa: c.receiptAmountPaisa,
    tid: c.receiptTid,
    network: c.receiptNetwork,
    orderNote: c.orderNote,
    edited: c.fieldsEdited,
    reason: c.verdictReason,
    evaluatedAt: c.lastEvaluatedAt,
    // §9.4 MarkUsed leaves the check fulfilled for a "predates" verdict.
    markedUsed: c.status == CheckStatus.fulfilled && c.verdict == VerdictCode.predatesLedger,
  );
  bool get needsAction =>
      status == CheckStatus.open || status == CheckStatus.frozen || status == CheckStatus.claimed;
}

/// A payment option shown on verdict 3 ("2 payments look the same").
class CandidateView {
  final String name;
  final int amountPaisa;
  final String detail;

  const CandidateView({required this.name, required this.amountPaisa, required this.detail});
}

/// One of the orders competing for a payment (verdict 5, Resolve conflict).
class OrderView {
  final String label;
  final String detail;
  final bool thisCheck;

  const OrderView({required this.label, required this.detail, this.thisCheck = false});
}

/// Label/value pair inside a card section.
typedef Row2 = (String, String);

/// Everything one verdict screen needs (§9.1).
class VerdictScreenData {
  final VerdictCode state;
  final bool holdDispatch;
  final bool mismatch;

  /// The payment is already linked to this order (check status `claimed`), so
  /// the screen offers Confirm order or Unlink, never "Link payment" again.
  final bool linked;

  /// Verdict 6 because PaidCheck wasn't listening at that time.
  final bool gap;

  /// Verdict 7 where the receipt shows no sender but one payment fits: the owner checks it by hand.
  /// [manualNote] is the sentence that names the payment; null when the payment is not known.
  final bool nameMissing;
  final String? manualNote;

  /// The payment that fits, shown big: who sent it and when it arrived.
  final String? manualName;
  final String? manualTime;
  final bool edited;
  final int checkId;
  final int checkedAt;

  /// Amount used in verdict 3's subtitle and the hero card.
  final int amountPaisa;
  final int ceilingPaisa;

  /// Small label above the main card ("PAYMENT FOUND").
  final String eyebrow;

  /// Show the big amount at the top of the main card (verdicts 1, 2).
  final bool showAmount;

  /// Card rows; sections are divided by a hairline.
  final List<List<Row2>> sections;

  final List<CandidateView> candidates;
  final List<OrderView> orders;

  /// Verdict 7b: what the screenshot claimed vs what actually arrived.
  final int? screenshotAmountPaisa;
  final int? actualAmountPaisa;
  final String? transactionId;

  const VerdictScreenData({
    required this.state,
    required this.checkId,
    required this.checkedAt,
    required this.amountPaisa,
    this.holdDispatch = false,
    this.mismatch = false,
    this.linked = false,
    this.gap = false,
    this.nameMissing = false,
    this.manualNote,
    this.manualName,
    this.manualTime,
    this.edited = false,
    this.ceilingPaisa = 500000,
    this.eyebrow = '',
    this.showAmount = false,
    this.sections = const [],
    this.candidates = const [],
    this.orders = const [],
    this.screenshotAmountPaisa,
    this.actualAmountPaisa,
    this.transactionId,
  });
}

/// What the person tapped on a verdict screen. The check flow performs the
/// matching DB action (§9.4); the screen only reports intent.
enum VerdictAction {
  confirmOrder,
  linkPayment,
  linkAndHold,
  ownerConfirmInBank,
  checkAgain,
  ownerPickPayment,
  ownerLinkUnnamed,
  rejectScreenshot,
  viewOriginalOrder,
  ownerChooseOrder,
  unlinkPayment,
  markUsed,
  notNow,
  backToHome,
}
