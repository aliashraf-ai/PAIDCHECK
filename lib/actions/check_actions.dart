import 'action_context.dart';
import 'claim_lock.dart';
import 'log_tid.dart';
import 'mark_fulfilled.dart';
import 'reject.dart';
import 'resolve_conflict.dart';

/// Every action the verdict screens and History can trigger (PRD §9.4).
class CheckActions {
  final ClaimLockAction claimLock;
  final MarkFulfilledAction markFulfilled;
  final LogTidAction logTid;
  final RejectAction reject;
  final UnlinkAction unlink;
  final ResolveConflictAction resolveConflict;

  CheckActions(ActionContext c)
      : claimLock = ClaimLockAction(c),
        markFulfilled = MarkFulfilledAction(c),
        logTid = LogTidAction(c),
        reject = RejectAction(c),
        unlink = UnlinkAction(c),
        resolveConflict = ResolveConflictAction(c);
}
