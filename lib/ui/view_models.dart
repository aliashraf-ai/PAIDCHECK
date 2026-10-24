/// Plain view data the screens render. Built from DB rows by the app, or by
/// the debug gallery from sample values.
library;

import '../core/db/database.dart';
import '../core/db/tables.dart';
import '../matcher/verdict.dart';

VerdictState verdictStateOf(VerdictCode c) => switch (c) {
      VerdictCode.verifiedMatch => VerdictState.verifiedMatch,
      VerdictCode.likelyMatch => VerdictState.likelyMatch,
      VerdictCode.multipleCandidates => VerdictState.multipleCandidates,
      VerdictCode.receiptAlreadyFulfilled => VerdictState.receiptAlreadyFulfilled,
      VerdictCode.conflictAlreadyClaimed => VerdictState.conflictAlreadyClaimed,
      VerdictCode.predatesLedger => VerdictState.predatesLedger,
      VerdictCode.noPaymentFound => VerdictState.noPaymentFound,
    };

/// One row in History (§10.2 item 8).
class CheckView {
  final int id;
  final int createdAt;
  final VerdictState verdict;
  final CheckStatus status;
  final String? name;
  final int? amountPaisa;
  final String? tid;
  final String? network;
  final String? orderNote;
  final bool edited;
  final String? reason;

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

  factory CheckView.fromRow(ScreenshotCheckRow r) => CheckView(
        id: r.id,
        createdAt: r.createdAt,
        verdict: verdictStateOf(r.verdict),
        status: r.status,
        name: r.receiptPayerName,
        amountPaisa: r.receiptAmountPaisa,
        tid: r.receiptTid,
        network: r.receiptNetwork,
        orderNote: r.orderNote,
        edited: r.fieldsEdited,
        reason: r.verdictReason,
        evaluatedAt: r.lastEvaluatedAt,
        // §9.4 MarkUsed leaves the check fulfilled for a "predates" verdict.
        markedUsed: r.status == CheckStatus.fulfilled &&
            r.verdict == VerdictCode.predatesLedger,
      );

  bool get needsAction =>
      status == CheckStatus.open ||
      status == CheckStatus.frozen ||
      status == CheckStatus.claimed;
}

/// A payment option shown on verdict 3 ("2 payments look the same").
class CandidateView {
  final String name;
  final int amountPaisa;
  final String detail;

  const CandidateView({
    required this.name,
    required this.amountPaisa,
    required this.detail,
  });
}

/// One of the orders competing for a payment (verdict 5, Resolve conflict).
class OrderView {
  final String label;
  final String detail;
  final bool thisCheck;

  const OrderView({
    required this.label,
    required this.detail,
    this.thisCheck = false,
  });
}

/// Label/value pair inside a card section.
typedef Row2 = (String, String);

/// Everything one verdict screen needs (§9.1).
class VerdictScreenData {
  final VerdictState state;
  final bool holdDispatch;
  final bool mismatch;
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
  rejectScreenshot,
  viewOriginalOrder,
  ownerChooseOrder,
  markUsed,
  notNow,
  backToHome,
}
