/// Invented values mirroring the Figma frames. Debug gallery only — never
/// imported from release code paths (the gallery is behind `kDebugMode`).
library;

import '../../core/models/models.dart';
import '../view_models.dart';

int _ago(Duration d) => DateTime.now().toUtc().millisecondsSinceEpoch - d.inMilliseconds;

/// Today at [hour]:[minute] local, as UTC millis.
int _today(int hour, int minute) {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day, hour, minute).toUtc().millisecondsSinceEpoch;
}

int _yesterday(int hour, int minute) {
  final n = DateTime.now().subtract(const Duration(days: 1));
  return DateTime(n.year, n.month, n.day, hour, minute).toUtc().millisecondsSinceEpoch;
}

class Sample {
  Sample._();

  static final checkedAt = _today(15, 42);

  static VerdictScreenData v1() => VerdictScreenData(
        state: VerdictCode.verifiedMatch,
        checkId: 128,
        checkedAt: checkedAt,
        amountPaisa: 250000,
        eyebrow: 'Payment found',
        showAmount: true,
        sections: const [
          [
            ('From', 'Ayesha Khan'),
            ('Received', 'Today, 3:41 PM'),
            ('Wallet', 'JazzCash'),
            ('Transaction ID', '8T4K2M9QXL'),
          ],
        ],
      );

  static VerdictScreenData v2() => VerdictScreenData(
        state: VerdictCode.likelyMatch,
        checkId: 128,
        checkedAt: checkedAt,
        amountPaisa: 320000,
        eyebrow: 'Transfer found',
        showAmount: true,
        sections: const [
          [
            ('From', 'Bilal Ahmed'),
            ('Received', '3:48 PM · 6 min after receipt'),
            ('Via', 'Raast · Meezan Bank'),
            ('Matched on', 'Amount + exact name'),
          ],
        ],
      );

  static VerdictScreenData v2b() => VerdictScreenData(
        state: VerdictCode.likelyMatch,
        holdDispatch: true,
        checkId: 128,
        checkedAt: checkedAt,
        amountPaisa: 1200000,
        eyebrow: 'Transfer found',
        showAmount: true,
        sections: const [
          [
            ('From', 'Hira Siddiqui'),
            ('Received', 'Today, 4:10 PM'),
            ('Via', 'IBFT · HBL'),
          ],
        ],
      );

  static VerdictScreenData v3() => VerdictScreenData(
        state: VerdictCode.multipleCandidates,
        checkId: 128,
        checkedAt: checkedAt,
        amountPaisa: 150000,
        candidates: const [
          CandidateView(
            name: 'Usman Tariq',
            amountPaisa: 150000,
            detail: 'Today, 4:02 PM · Raast · UBL',
          ),
          CandidateView(
            name: 'Usman Tariq',
            amountPaisa: 150000,
            detail: 'Today, 4:09 PM · Raast · UBL',
          ),
        ],
      );

  static VerdictScreenData v4() => VerdictScreenData(
        state: VerdictCode.receiptAlreadyFulfilled,
        checkId: 128,
        checkedAt: checkedAt,
        amountPaisa: 250000,
        eyebrow: 'Original use',
        sections: const [
          [
            ('Confirmed', 'Today, 11:20 AM'),
            ('Order note', 'Red velvet cake · #A-114'),
          ],
          [
            ('Amount', 'Rs 2,500'),
            ('Transaction ID', '8T4K2M9QXL'),
          ],
        ],
      );

  static VerdictScreenData v5() => VerdictScreenData(
        state: VerdictCode.conflictAlreadyClaimed,
        checkId: 128,
        checkedAt: checkedAt,
        amountPaisa: 400000,
        orders: const [
          OrderView(label: 'Order A', detail: 'Claimed today, 2:10 PM · Rs 4,000 · Zara Ali'),
          OrderView(
            label: 'Order B · this check',
            detail: 'Scanned just now · Rs 4,000 · Zara Ali',
            thisCheck: true,
          ),
        ],
      );

  static VerdictScreenData v6() => VerdictScreenData(
        state: VerdictCode.predatesLedger,
        checkId: 128,
        checkedAt: checkedAt,
        amountPaisa: 180000,
        eyebrow: 'Screenshot details',
        sections: const [
          [
            ('Date on screenshot', '12 Oct, 6:15 PM'),
            ('PaidCheck set up', '18 Oct, 10:02 AM'),
          ],
          [
            ('Amount', 'Rs 1,800'),
            ('Transaction ID', '7QX2LM40PA'),
          ],
        ],
      );

  static VerdictScreenData v7() => VerdictScreenData(
        state: VerdictCode.noPaymentFound,
        checkId: 128,
        checkedAt: checkedAt,
        amountPaisa: 600000,
        eyebrow: 'From the screenshot',
        sections: const [
          [
            ('Amount', 'Rs 6,000'),
            ('Sender', 'Kamran Javed'),
            ('Time on screenshot', 'Today, 4:31 PM'),
          ],
        ],
      );

  /// Verdict 7 where the receipt shows no sender but one payment fits (orange, owner links by hand).
  static VerdictScreenData v7c({bool linked = false}) => VerdictScreenData(
        state: VerdictCode.noPaymentFound,
        nameMissing: true,
        linked: linked,
        checkId: 128,
        checkedAt: checkedAt,
        amountPaisa: 1000,
        manualNote:
            "Receipt doesn't show the sender's name. A Rs 10 payment from RAWAL ABBAS arrived at 01:53. "
            "Ask the buyer to expand 'Additional Information' and resend, or confirm yourself.",
        eyebrow: 'From the screenshot',
        sections: const [
          [('Amount', 'Rs 10'), ('Time on screenshot', 'Today, 1:53 AM'), ('Sender', 'Not shown')],
          [('Payment from', 'Rawal Abbas'), ('Received', 'Today, 1:53 AM'), ('Via', 'Bank transfer')],
        ],
      );

  static VerdictScreenData v7b() => VerdictScreenData(
        state: VerdictCode.noPaymentFound,
        mismatch: true,
        checkId: 128,
        checkedAt: checkedAt,
        amountPaisa: 2500000,
        screenshotAmountPaisa: 2500000,
        actualAmountPaisa: 250000,
        transactionId: '8T4K2M9QXL',
      );

  // ─── History / Payments rows ───

  static ScreenshotCheck _check({
    required int id,
    required int at,
    required VerdictCode verdict,
    required CheckStatus status,
    required String name,
    required int amount,
    String? tid,
    String? network,
    String? note,
    int? evaluated,
  }) =>
      ScreenshotCheck(
        id: id,
        createdAt: at,
        imageSha256: 'sample$id',
        receiptNetwork: network,
        receiptTid: tid,
        receiptAmountPaisa: amount,
        receiptPayerName: name,
        fieldsEdited: false,
        verdict: verdict,
        status: status,
        orderNote: note,
        lastEvaluatedAt: evaluated ?? at,
      );

  static List<ScreenshotCheck> checks() => [
        _check(
          id: 128,
          at: _today(15, 41),
          verdict: VerdictCode.verifiedMatch,
          status: CheckStatus.fulfilled,
          name: 'ayesha khan',
          amount: 250000,
          tid: '8T4K2M9QXL',
          network: 'jazzcash',
          note: 'Chocolate fudge cake',
          evaluated: _today(15, 43),
        ),
        _check(
          id: 127,
          at: _today(15, 48),
          verdict: VerdictCode.likelyMatch,
          status: CheckStatus.claimed,
          name: 'bilal ahmed',
          amount: 320000,
        ),
        _check(
          id: 126,
          at: _today(16, 20),
          verdict: VerdictCode.conflictAlreadyClaimed,
          status: CheckStatus.frozen,
          name: 'zara ali',
          amount: 400000,
        ),
        _check(
          id: 125,
          at: _today(16, 31),
          verdict: VerdictCode.noPaymentFound,
          status: CheckStatus.open,
          name: 'kamran javed',
          amount: 600000,
        ),
        _check(
          id: 124,
          at: _today(13, 5),
          verdict: VerdictCode.receiptAlreadyFulfilled,
          status: CheckStatus.rejected,
          name: '',
          amount: 250000,
        ),
        _check(
          id: 123,
          at: _yesterday(19, 14),
          verdict: VerdictCode.verifiedMatch,
          status: CheckStatus.fulfilled,
          name: 'sana malik',
          amount: 120000,
        ),
        _check(
          id: 122,
          at: _yesterday(17, 2),
          verdict: VerdictCode.predatesLedger,
          status: CheckStatus.fulfilled,
          name: 'imran ali',
          amount: 180000,
        ),
      ];

  static LedgerPayment _pay(
    int id,
    String name,
    PaymentNetwork net,
    int amount,
    int at,
    PaymentStatus status,
  ) =>
      LedgerPayment(
        id: id,
        sourcePackage: 'sample',
        network: net,
        amountPaisa: amount,
        senderName: name,
        receivedAt: at,
        status: status,
      );

  static List<LedgerPayment> payments() => [
        _pay(1, 'ayesha khan', PaymentNetwork.jazzcash, 250000, _today(15, 41), PaymentStatus.fulfilled),
        _pay(2, 'bilal ahmed', PaymentNetwork.bankMeezan, 320000, _today(15, 48), PaymentStatus.claimed),
        _pay(3, 'hira siddiqui', PaymentNetwork.bankHbl, 1200000, _today(16, 10), PaymentStatus.unclaimed),
        _pay(4, 'usman tariq', PaymentNetwork.bankMeezan, 150000, _today(16, 9), PaymentStatus.unclaimed),
        _pay(5, 'usman tariq', PaymentNetwork.bankMeezan, 150000, _today(16, 2), PaymentStatus.unclaimed),
        _pay(6, 'zara ali', PaymentNetwork.nayapay, 400000, _today(14, 5), PaymentStatus.claimed),
        _pay(7, 'sana malik', PaymentNetwork.easypaisa, 120000, _ago(const Duration(hours: 1)), PaymentStatus.fulfilled),
      ];
}
