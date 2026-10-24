/// Log TID action (§9.4).
///
/// From PREDATES_LEDGER (6): add receipt TID to used_receipts, check → fulfilled.
/// Requires Owner PIN. Disabled if TID is null.
/// Implementation deferred to M5.
library;

/// Log a TID from a pre-ledger receipt to prevent reuse.
class LogTidAction {
  // TODO: Implement in M5. Must run in a single DB transaction.
  // Requires Owner PIN.
}
