import '../core/models/models.dart';

/// What an action did (PRD §9.4).
sealed class ActionResult {
  const ActionResult();
}

/// The change was made. [check] is the check as stored afterwards.
class ActionDone extends ActionResult {
  final ScreenshotCheck check;
  const ActionDone(this.check);
}

/// The matcher, re-run first, no longer agrees with what the person saw:
/// nothing was changed, and the check now carries [verdict].
class ActionAborted extends ActionResult {
  final Verdict verdict;
  const ActionAborted(this.verdict);
}

enum RefusalReason {
  /// "No transaction ID to mark".
  noTid,

  /// A large-amount order needs the owner's bank-app confirmation.
  needsOwnerConfirmation,

  /// The check is not in a state this action applies to.
  notAllowed,
}

class ActionRefused extends ActionResult {
  final RefusalReason reason;
  const ActionRefused(this.reason);
}
