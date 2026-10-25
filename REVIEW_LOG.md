# REVIEW_LOG

_Summary is written at the top when every module passes (see "Finish" in REVIEW_TASK.md)._

Branch: `refactor/architecture-pass` · Baseline commit: `6afedd5`

---

## 1. core / domain models — PASS

**Was wrong**
- Domain enums (`PaymentNetwork`, `PaymentStatus`, `CheckStatus`, `VerdictCode`, …) lived in `core/db/tables.dart`, which imports drift, so the UI and matcher had to import the database layer to get an enum.
- Two parallel verdict enums (`VerdictState` in `matcher/`, `VerdictCode` in `tables.dart`) plus string-typed `status`/`verdict` fields in the matcher models. Easy to mis-map; nothing stopped a string typo from comparing unequal.
- `ScreenshotCheck` did not exist as a domain entity; `parent_check_id` / `counted` (PRD §6.2) were nowhere in the model.
- `core/time.dart` read the system clock directly and mixed display formatting into the domain. `Durations` shadowed Flutter's `Durations`.
- `parseAmountToPaisa` stripped every comma, so `"15,00"` (possibly a decimal comma) parsed as Rs 1,500. `extractAmountsFromText` matched digits inside TIDs and was unused.
- `normaliseDigits("0300****567")` returned `0300567`, which is not a suffix of the real number.
- `doDigitsMatch` / `doDigitsConflict` were two copies of the same logic. No helper for exact name equality, so the matcher would have re-implemented it.
- `toString()` on payment models would have printed amounts/names into any log that formatted them.

**Changed**
- New `core/models/`: `enums.dart` (pure, with ids/codes and conservative fallbacks), `receipt_fields.dart`, `ledger_payment.dart`, `check_models.dart` (`UsedReceipt`, `CheckSummary`, `ScreenshotCheck`), `matcher_settings.dart`, `verdict.dart`, barrel `models.dart`. Single `VerdictCode`; `VerdictReason` enum replaces reason strings. `VerdictState` and `matcher/verdict.dart` deleted.
- `tables.dart` now imports the enums instead of defining them. UI files stopped importing `core/db/tables.dart`.
- `time.dart`: `Clock` interface, `SystemClock`, `FixedClock`, `Span`. Display formatting moved to `ui/kit/format.dart`.
- `money.dart`: commas must be genuine thousands separators (western or lakh grouping), otherwise null. Removed `extractAmountsFromText`.
- `names.dart`: `normaliseDigits` keeps only the digits after the last mask; `doDigitsMatch` = `!doDigitsConflict`; new `namesMatchExactly`.
- `toString()` on `ReceiptFields`, `LedgerPayment`, `ScreenshotCheck` is redacted.
- `test/architecture_test.dart` enforces that domain files import no Flutter/drift/IO/network and only other domain files.

**Tests added** — `core_models_test.dart` (enums, entities, redaction, clock), `money_names_edge_test.dart` (strict amounts, exact names, masked digits, TID), `architecture_test.dart`. Suite: 162 passing.

**Deferred** — the drift `ScreenshotChecks` table still lacks `parent_check_id` / `counted` (module 3). `LedgerPayment.network` for receipts uses the closed `PaymentNetwork` enum; an unknown bank maps to `unknown` rather than failing (see Decisions).

---

## 2. notification parser (+ listener filter, inbox, rule files) — PASS

**Was wrong**
- **No consent gate at all.** The listener read extras and parsed before any consent check; the Dart `setConsent` had no native handler (PRD 7.1 step 1, 12.5).
- **Simulator in release.** `simulateNotification` / `postNotification` were handled in the main source set: a release build accepted fake notifications over the channel, bypassed consent, and echoed parsed fields back (PRD 16.3, 16.4).
- **Not testable without Android.** `NotificationParser` took a `Context` and called `DebugConfig` in its constructor; the listener service held all the logic.
- Raw text was read from the notification *before* the allowlist/deny checks, and `toString()` on the parsed result would print amounts/TIDs.
- Parse errors incremented a counter only; no package/length/format mask as the PRD requires.
- Deny list was missing `com.truecaller`. Enabled-packages setting was trusted as-is (a bad value could widen what is read). No release gate for PLACEHOLDER rules (PRD 7.3).
- Two copies of the allowlist (Kotlin `ParserRules`, Dart `allowlist.dart`) that could drift from the rule file.
- No `<queries>` for the allowlist, so on Android 11+ `installedPackages` returned nothing; the manifest still had the template's PROCESS_TEXT query.
- Rule shape validation did not check `status`, pattern compilation or the required `amount` group, and was welded to `rootBundle`.
- No catch-up of notifications already in the shade when the listener reconnects (PRD 7.1).

**Changed**
- Kotlin split into pure classes (`NotificationRules`, `NotificationParser`, `FormatMask`/`ParseErrorSink`, `DenyList`, `WalletPackagePolicy`, `NotificationPipeline` with `ConsentStore`/`InboxSink`/`PaymentRecordedListener` interfaces) and a thin Android adapter (`PaidCheckListenerService`, `ListenerComponents`). The notification text is behind a lazy `read()`, only called after consent and the package policy pass.
- Policy order: deny list → debug packages → rule-file allowlist → release placeholder gate → owner selection. No saved selection means nothing is listened to.
- `setConsent` implemented natively (`SharedPrefsConsentStore`). Catch-up of `activeNotifications` on connect.
- Simulator handlers moved to `DebugBridge` (debug source set only; release/profile have a no-op stub). It now runs through the real pipeline and reports only a boolean.
- `ParsedNotification`, `PostedNotification`, `NotificationText` have redacted `toString`.
- `ParserRules.kt` deleted. The rule file is now the single allowlist for both runtimes (`walletPackagesOf` in Dart, `NotificationRules.walletPackages` in Kotlin). `<queries>` lists exactly those packages; the template query was removed.
- Dart: `core/rules_shape.dart` (pure) validates version, status (`PLACEHOLDER`/`VERIFIED`), compilable pattern, required `amount` group; `rules_validator.dart` is now a thin loader.

**Tests added**
- Kotlin (now 36, all green): `NotificationPipelineTest` (nothing read before consent, deny list incl. default SMS app, user selection can't widen, placeholder gate, outgoing/OTP/promo not recorded, consent withdrawal, balance in raw text never reaches storage, parse-miss reports no content, redacted `toString`), `NotificationRulesTest` (wallet set, debug packages not wallets, verified gate, broken pattern, shipped rules have positive+negative fixtures per package, manifest `<queries>` == allowlist), `DenyListAndMaskTest`, `InboxSchemaTest` (inbox columns pinned; no column can hold raw text or a balance). The original fixture and privacy-lint tests still pass.
- Dart: `rules_shape_test.dart` (12 tests).

**Verified** `:app:testDebugUnitTest` green; `:app:compileReleaseKotlin` and `:app:compileProfileKotlin` compile with the stubs.

**Deferred**
- Real (VERIFIED) rules wait for the field test (PRD 15): until then release builds listen to nothing, which is the PRD's intended gate.
- `FLAG_SECURE` and `setSecure` bridge come with the UI module.

---
