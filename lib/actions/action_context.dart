import '../check/check_evaluator.dart';
import '../core/models/models.dart';
import '../core/time.dart';
import 'action_result.dart';

/// What every action works with. Actions run inside [tx] and start by
/// re-running the matcher on the check's saved details (PRD §9.4).
class ActionContext {
  final LedgerRepository ledger;
  final CheckRepository checks;
  final UsedReceiptRepository used;
  final ConflictRepository conflicts;
  final CheckEvaluator evaluator;
  final TransactionRunner tx;
  final Clock clock;

  const ActionContext({
    required this.ledger,
    required this.checks,
    required this.used,
    required this.conflicts,
    required this.evaluator,
    required this.tx,
    required this.clock,
  });

  Future<ScreenshotCheck> load(int checkId) async {
    final c = await checks.byId(checkId);
    if (c == null) throw StateError('No check with id $checkId');
    return c;
  }

  /// The matcher's current answer for [c], with [c] itself excluded from
  /// "already used / claimed by another".
  Future<Verdict> rerun(ScreenshotCheck c) => evaluator.run(
        CheckEvaluator.fieldsOf(c),
        c.imageSha256,
        selfCheckId: c.id,
        now: clock.nowMillis(),
      );

  /// True when [v] is not what the person was looking at.
  bool changed(ScreenshotCheck c, Verdict v) =>
      v.code != c.verdict ||
      v.matchedPaymentId != c.matchedPaymentId ||
      v.candidatePaymentIds.length != c.candidatePaymentIds.length;

  /// Stores the new verdict and reports the abort.
  Future<ActionAborted> abort(ScreenshotCheck c, Verdict v) async {
    await checks.updateVerdict(c.id, verdict: v, at: clock.nowMillis());
    return ActionAborted(v);
  }

  Future<ActionDone> done(int checkId) async => ActionDone(await load(checkId));
}
