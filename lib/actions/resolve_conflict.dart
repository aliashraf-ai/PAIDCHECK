/// Resolve Conflict action (§9.4).
///
/// Owner PIN required. Options: a_wins, b_wins, both_rejected.
/// Implementation deferred to M5.
library;

/// Resolve a conflict between two checks claiming the same payment.
class ResolveConflictAction {
  // TODO: Implement in M5. Must run in a single DB transaction.
  // Requires Owner PIN.
  // a_wins / b_wins: winner keeps/gets claim, loser → rejected.
  // both_rejected: payment → unclaimed, both checks → rejected.
}
