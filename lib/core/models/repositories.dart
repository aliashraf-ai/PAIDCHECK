/// Repository interfaces: the only way the rest of the app reads or writes
/// stored data. Pure Dart; the drift implementations live in `lib/core/db/`
/// and `lib/ledger/`. State and UI depend on these, never on the database.
library;

import 'app_settings.dart';
import 'check_models.dart';
import 'conflict.dart';
import 'enums.dart';
import 'ledger_payment.dart';
import 'payment_draft.dart';
import 'tracking_gap.dart';
import 'verdict.dart';

/// `ledger_payments` (PRD §6.1).
abstract interface class LedgerRepository {
  /// Every payment, newest first, kept live.
  Stream<List<LedgerPayment>> watchAll();

  /// Payments received at or after [receivedAt], oldest first (matcher input).
  Future<List<LedgerPayment>> receivedSince(int receivedAt);

  Future<List<LedgerPayment>> all();

  Future<LedgerPayment?> byId(int id);

  /// Adds [draft] unless its dedupe key exists (PRD §7.4). True if added.
  /// Real failures are thrown, never swallowed.
  Future<bool> insertIfNew(PaymentDraft draft);

  /// unclaimed -> claimed by [checkId].
  Future<void> claim(int paymentId, int checkId);

  /// -> fulfilled.
  Future<void> fulfill(int paymentId, int at);

  /// claimed -> unclaimed.
  Future<void> release(int paymentId);
}

/// `screenshot_checks` (PRD §6.2).
abstract interface class CheckRepository {
  Stream<List<ScreenshotCheck>> watchAll();

  Future<ScreenshotCheck?> byId(int id);

  /// Stores [check] and returns its new id. `check.id` is ignored.
  Future<int> insert(ScreenshotCheck check);

  /// Records a new verdict for the check's saved fields (Check again).
  Future<void> updateVerdict(int id, {required Verdict verdict, required int at});

  Future<void> setStatus(
    int id,
    CheckStatus status, {
    int? matchedPaymentId,
    bool clearMatch = false,
  });

  /// What the matcher needs about earlier checks (PRD §9.2).
  Future<List<CheckSummary>> summaries();

  /// Open "no payment" / "several candidates" checks recent enough that a new
  /// payment could resolve them (PRD §7.4).
  Future<List<ScreenshotCheck>> openForReevaluation({required int createdSince});
}

/// `used_receipts` (PRD §6.3).
abstract interface class UsedReceiptRepository {
  /// Every used TID, keyed by TID (matcher input).
  Future<Map<String, UsedReceipt>> all();

  Future<UsedReceipt?> byTid(String tid);

  /// Marks a TID as used. An existing record is kept: the original order
  /// time must not move.
  Future<void> add(UsedReceipt receipt);
}

/// `conflicts` (PRD §6.4).
abstract interface class ConflictRepository {
  Future<int> create({
    required int paymentId,
    required int existingCheckId,
    required int newCheckId,
    required int at,
  });

  Future<Conflict?> byId(int id);

  /// The unresolved conflict over [paymentId], if any.
  Future<Conflict?> openFor(int paymentId);

  Stream<List<Conflict>> watchOpen();

  Future<void> resolve(int id, ConflictResolution resolution, int at);
}

/// `settings` (PRD §6.5, §11), typed.
abstract interface class SettingsRepository {
  /// Current settings; out-of-range values are replaced by their defaults.
  Future<AppSettings> load();

  Stream<AppSettings> watch();

  Future<void> setMatching({
    required int ceilingPaisa,
    required int matchWindowMinutes,
    required int lookbackDays,
  });

  Future<void> setShopName(String name);

  Future<void> setLanguage(String code);

  Future<void> setEnabledPackages(List<String> packages);

  Future<void> setConsentGivenAt(int at);

  /// End of onboarding: records "PaidCheck set up" and flags completion.
  Future<void> completeOnboarding(int now);

  Future<String?> getRaw(String key);
}

/// `tracking_gaps`: when notification tracking was (or may have been) down.
abstract interface class TrackingGapRepository {
  Future<List<TrackingGap>> all();

  /// The gap that has no end yet, if any.
  Future<TrackingGap?> open();

  Future<void> start(int startAt);

  Future<void> end(int id, int endAt);

  /// Adds a gap that is already over.
  Future<void> addClosed(int startAt, int endAt);

  /// Last time the app saw the listener working (UTC ms, 0 = never).
  Future<int> lastHealthyAt();

  Future<void> markHealthy(int at);
}

/// Free checks used per week (`free_usage`). Not cleared by "Delete all
/// PaidCheck data", so wiping the app's data does not hand out new checks.
abstract interface class FreeUsageRepository {
  /// Free checks used in the week that starts at [weekStart] (UTC ms).
  Future<int> usedIn(int weekStart);

  Future<void> increment(int weekStart);

  /// Sets the count to [used] if that is higher than what is stored (the
  /// server's count wins; a stale answer never lowers it).
  Future<void> raiseTo(int weekStart, int used);
}

/// Retention and "Delete all PaidCheck data" (PRD §6.8).
abstract interface class LifecycleRepository {
  /// Applies the retention rules as of [now]. Safe to run on every start.
  Future<void> purgeExpired({required int now});

  /// Deletes everything except the install ID.
  Future<void> deleteAll();
}

/// Runs several repository calls as one all-or-nothing database transaction
/// (PRD §9.4: every action is a single transaction).
abstract interface class TransactionRunner {
  Future<T> run<T>(Future<T> Function() action);
}
