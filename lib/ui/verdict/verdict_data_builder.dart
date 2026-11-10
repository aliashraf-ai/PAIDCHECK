import '../../check/check_flow.dart';
import '../../core/models/models.dart';
import '../kit/kit.dart';
import '../view_models.dart';

/// Turns a stored check and its records into what the verdict screen shows
/// (PRD §9.1). Only amount, sender, time, wallet and TID are ever shown.
VerdictScreenData buildVerdictData(CheckOutcome o, AppSettings settings) {
  final c = o.check;
  final p = o.payment;
  final tid = c.receiptTid;
  final name = displayName(c.receiptPayerName);
  final amount = p?.amountPaisa ?? c.receiptAmountPaisa ?? 0;
  final wallet = p == null ? null : networkLabel(p.network.id);

  // The check's status decides what the screen is: a frozen check is a
  // conflict whatever verdict it was stored with (the earlier order of a
  // conflict keeps its old "likely match"), and a claimed one is linked.
  final state = c.status == CheckStatus.frozen ? VerdictCode.conflictAlreadyClaimed : c.verdict;

  VerdictScreenData data({
    String eyebrow = '',
    bool showAmount = false,
    List<List<Row2>> sections = const [],
    List<CandidateView> candidates = const [],
    List<OrderView> orders = const [],
    bool mismatch = false,
    bool nameMissing = false,
    String? manualNote,
    String? manualName,
    String? manualTime,
  }) => VerdictScreenData(
    state: state,
    checkId: c.id,
    checkedAt: c.createdAt,
    amountPaisa: amount,
    holdDispatch: c.holdDispatch,
    mismatch: mismatch,
    linked: c.status == CheckStatus.claimed,
    gap: c.verdictReason == VerdictReason.trackingGap,
    nameMissing: nameMissing,
    manualNote: manualNote,
    manualName: manualName,
    manualTime: manualTime,
    edited: c.fieldsEdited,
    ceilingPaisa: settings.ceilingPaisa,
    eyebrow: eyebrow,
    showAmount: showAmount,
    sections: sections,
    candidates: candidates,
    orders: orders,
    screenshotAmountPaisa: mismatch ? c.receiptAmountPaisa : null,
    actualAmountPaisa: mismatch ? p?.amountPaisa : null,
    transactionId: mismatch ? tid : null,
  );

  switch (state) {
    case VerdictCode.verifiedMatch:
      return data(
        eyebrow: 'Payment found',
        showAmount: true,
        sections: [
          [
            ('From', displayName(p?.senderName ?? c.receiptPayerName)),
            if (p != null) ('Received', formatDayClock(p.receivedAt)),
            if (wallet != null) ('Wallet', wallet),
            if (tid != null) ('Transaction ID', tid),
          ],
        ],
      );
    case VerdictCode.likelyMatch:
      return data(
        eyebrow: 'Transfer found',
        showAmount: true,
        sections: [
          [
            ('From', displayName(p?.senderName ?? c.receiptPayerName)),
            if (p != null) ('Received', formatDayClock(p.receivedAt)),
            if (wallet != null) ('Via', wallet),
            ('Matched on', 'Amount + exact name'),
          ],
        ],
      );
    case VerdictCode.multipleCandidates:
      return data(
        candidates: [
          for (final x in o.candidates)
            CandidateView(
              name: displayName(x.senderName),
              amountPaisa: x.amountPaisa,
              detail: '${formatDayClock(x.receivedAt)} · ${networkLabel(x.network.id)}',
            ),
        ],
      );
    case VerdictCode.receiptAlreadyFulfilled:
      final use = o.originalUse;
      final note = o.originalCheck?.orderNote;
      return data(
        eyebrow: 'Original use',
        sections: [
          [
            if (use != null) ('Confirmed', formatDayClock(use.usedAt)),
            if (note != null) ('Order note', note),
          ],
          [
            if (c.receiptAmountPaisa != null) ('Amount', formatRs(c.receiptAmountPaisa!)),
            if (tid != null) ('Transaction ID', tid),
          ],
        ],
      );
    case VerdictCode.conflictAlreadyClaimed:
      // Order A is the earlier order (it holds the link), B the newer one. This
      // check can be either, when it is opened again from Needs attention.
      final other = o.otherClaimant;
      final thisIsA = o.conflict != null && o.conflict!.checkAId == c.id;
      String detail(ScreenshotCheck x, String when) =>
          '$when · ${formatRs(x.receiptAmountPaisa ?? amount)} · ${displayName(x.receiptPayerName)}';
      final mine = OrderView(
        label: '${thisIsA ? 'Order A' : 'Order B'} · this check',
        detail: detail(
          c,
          thisIsA
              ? 'Claimed ${formatDayClock(c.createdAt)}'
              : 'Scanned ${formatDayClock(c.createdAt)}',
        ),
        thisCheck: true,
      );
      final theirs = other == null
          ? null
          : OrderView(
              label: thisIsA ? 'Order B' : 'Order A',
              detail: detail(
                other,
                thisIsA
                    ? 'Scanned ${formatDayClock(other.createdAt)}'
                    : 'Claimed ${formatDayClock(other.createdAt)}',
              ),
            );
      return data(orders: [if (thisIsA) mine, ?theirs, if (!thisIsA) mine]);
    case VerdictCode.predatesLedger:
      return data(
        eyebrow: 'Screenshot details',
        sections: [
          [
            if (c.receiptTime != null) ('Date on screenshot', formatDayClock(c.receiptTime!)),
            if (settings.ledgerStartAt > 0)
              ('PaidCheck set up', formatDayClock(settings.ledgerStartAt)),
          ],
          [
            if (c.receiptAmountPaisa != null) ('Amount', formatRs(c.receiptAmountPaisa!)),
            if (tid != null) ('Transaction ID', tid),
          ],
        ],
      );
    case VerdictCode.noPaymentFound:
      if (c.verdictReason == VerdictReason.senderNameMissing) {
        return data(
          nameMissing: true,
          manualNote: p == null
              ? null
              : "Receipt doesn't show the sender's name. A ${formatRs(p.amountPaisa)} payment from "
                    '${displayName(p.senderName).toUpperCase()} arrived at ${_hhmm(p.receivedAt)}. '
                    "Ask the buyer to expand 'Additional Information' and resend, or confirm yourself.",
          manualName: p == null ? null : displayName(p.senderName).toUpperCase(),
          manualTime: p == null ? null : formatDayClock(p.receivedAt),
          eyebrow: 'On the screenshot',
          sections: [
            [
              if (c.receiptAmountPaisa != null) ('Amount', formatRs(c.receiptAmountPaisa!)),
              if (c.receiptTime != null) ('Time', formatDayClock(c.receiptTime!)),
              ('Sender', 'Not shown'),
              if (wallet != null) ('Via', wallet),
            ],
          ],
        );
      }
      return data(
        mismatch: c.verdictReason == VerdictReason.tidAmountMismatch,
        eyebrow: 'From the screenshot',
        sections: [
          [
            if (c.receiptAmountPaisa != null) ('Amount', formatRs(c.receiptAmountPaisa!)),
            if (c.receiptPayerName != null) ('Sender', name),
            if (c.receiptTime != null) ('Time on screenshot', formatDayClock(c.receiptTime!)),
          ],
        ],
      );
  }
}

/// 24-hour "01:53", the way the payment notification shows it.
String _hhmm(int millis) {
  final dt = toLocalDisplay(millis);
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(dt.hour)}:${two(dt.minute)}';
}
