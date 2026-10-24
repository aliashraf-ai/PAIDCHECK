/// Mark Fulfilled action (§9.4).
///
/// From VERIFIED_MATCH (1) or claimed check:
/// payment → fulfilled, check → fulfilled, receipt TID → used_receipts.
/// Implementation deferred to M5.
library;

/// Mark a payment as fulfilled and the check as complete.
class MarkFulfilledAction {
  // TODO: Implement in M5. Must run in a single DB transaction
  // and re-run the matcher first; if verdict changed, abort (§9.4).
  // If hold_dispatch applies, require owner confirmation + PIN.
}
