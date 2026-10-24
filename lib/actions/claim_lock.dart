/// Claim & Lock action (§9.4).
///
/// From LIKELY_MATCH (verdict 2): payment → claimed, check → claimed.
/// Implementation deferred to M5.
library;

/// Claim a payment for a check, locking it from other checks.
class ClaimLockAction {
  // TODO: Implement in M5. Must run in a single DB transaction
  // and re-run the matcher first; if verdict changed, abort (§9.4).
}
