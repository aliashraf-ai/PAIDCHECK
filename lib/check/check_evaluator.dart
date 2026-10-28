import '../core/models/models.dart';
import '../matcher/matcher.dart';

/// Gathers what the matcher needs from the repositories and runs it. The one
/// place the app calls `match()`, so the check flow and every action see the
/// same inputs (PRD §9.2, §9.4 "re-runs the matcher first").
class CheckEvaluator {
  final LedgerRepository _ledger;
  final CheckRepository _checks;
  final UsedReceiptRepository _used;
  final TrackingGapRepository _gaps;
  final SettingsRepository _settings;

  const CheckEvaluator({
    required this._ledger,
    required this._checks,
    required this._used,
    required this._gaps,
    required this._settings,
  });

  /// [selfCheckId] is the check being re-evaluated, if it already exists.
  Future<Verdict> run(
    ReceiptFields fields,
    String imageSha256, {
    int? selfCheckId,
    required int now,
  }) async {
    final settings = await _settings.load();
    return match(
      receipt: fields,
      imageSha256: imageSha256,
      ledger: await _ledger.all(),
      usedReceipts: await _used.all(),
      priorChecks: await _checks.summaries(),
      ledgerStartAt: settings.ledgerStartAt,
      now: now,
      settings: settings.toMatcherSettings(),
      gaps: await _gaps.all(),
      selfCheckId: selfCheckId,
    );
  }

  /// The saved, unchanged details of [c] (Check again re-runs on these).
  static ReceiptFields fieldsOf(ScreenshotCheck c) => ReceiptFields(
        network: c.receiptNetwork == null ? null : PaymentNetwork.fromString(c.receiptNetwork!),
        tid: c.receiptTid,
        amountPaisa: c.receiptAmountPaisa,
        payerName: c.receiptPayerName,
        payerDigits: c.receiptPayerDigits,
        receiptTime: c.receiptTime,
      );
}
