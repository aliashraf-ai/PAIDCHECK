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

### Module 2 re-review (scoped pass) — one line per issue

- Parser language: PRD §5/§7.1 puts it in Kotlin (listener runs without the Flutter engine), so "pure Dart" was not applied; the parser is pure Kotlin with no Android types. Logged under Decisions for Ali to confirm.
- No consent gate before reading notifications: fixed (`ConsentStore`, text read lazily only after consent and package policy pass).
- Parser took a `Context` and called `DebugConfig`: fixed (`NotificationParser(rules, errors)`, no Android types).
- Parse misses were only counted: fixed (package, length and format mask only, via `ParseErrorSink`; the single `Log.w` has no content).
- Raw text could reach `toString()`/logs: fixed (`ParsedNotification`, `PostedNotification`, `NotificationText` are redacted).
- SMS/messaging filter: fixed (deny list incl. `com.truecaller` and the default SMS app, checked first, intersected with the rule-file allowlist; user selection can't widen it).
- Simulator reachable in release: fixed (moved to debug-only `DebugBridge`).
- Two allowlists that could drift: fixed (rule file is the single source for Kotlin and Dart; manifest `<queries>` checked against it).
- `ListenerComponents.kt` did two jobs (wiring + consent store): fixed this pass (`SharedPrefsConsentStore.kt` split out).
- File size: all module 2 files are under 110 lines.
- Tests: no new tests this pass. Already present from the first pass: `a balance in the raw text never reaches storage`, `messaging and SMS apps are never read even with consent and a user selection`, `InboxSchemaTest`.
- Verification: `flutter analyze` clean; `flutter test` 242 passed; `:app:testDebugUnitTest` BUILD SUCCESSFUL.

**Module 2: parser — DONE**

---

## 3. ledger storage — scoped pass

Checked the earlier partial work first (schema v2, migration, repositories, `test/data/*`); kept it and finished the gaps. One line per issue:

- `screenshot_checks` lacked `parent_check_id`, `counted` (and `hold_dispatch`) vs PRD §6.2: fixed earlier with a real v1→v2 migration (`addColumn` + indices, data kept; no drop-and-recreate). Verified by `schema_migration_test.dart` (exact PRD column lists for all 5 tables, and a v1 database with rows migrated in place).
- Repositories were concrete drift classes, so state could depend on drift: fixed. Interfaces (`LedgerRepository`, `CheckRepository`, `UsedReceiptRepository`, `ConflictRepository`, `SettingsRepository`, `LifecycleRepository`) now live in the domain (`core/models/repositories.dart`, no drift import); drift implementations are `Drift*Repository`; `state/data_providers.dart` is the only file that builds them.
- UI/state touching the database: none found; now enforced by an architecture test (UI and state may not import drift, `core/db/`, or the drift repositories).
- `PaidCheckDatabase` did two jobs (schema/migration and "delete all"): the wipe moved into `DriftLifecycleRepository.deleteAll`.
- Ingestor swallowed all insert errors and could ack (and lose) payments: fixed earlier (`insertIfNew` rethrows; ack only what committed).
- Ledger content: `ledger_payments` holds only the PRD §6.1 columns (amount, TID, sender name/digits, time, ids, status, dedupe key). No raw text or balance column exists; pinned by the schema test.
- Local Pro/free-check flags in plain settings (PRD §13.1 forbids): removed in the migration.
- File size: all module 3 files are under 150 lines (generated `database.g.dart` excluded).
- Tests this pass: 1 new (`data access goes through repository interfaces`, 2 assertions). Earlier pass already added the schema, migration, repository, retention and ingestor tests.
- Verification: `flutter analyze` clean; `flutter test` 244 passed.
- Deferred: `PaidCheckBridge` (`lib/bridge/`) is one static class covering inbox, listener status, battery, packages and consent; splitting it means changing call sites in `ui/` and `state/`, which belong to modules 7 and 8.

**Module 3: ledger storage — DONE**

---

## 4. matcher

The matcher was a stub that always returned "No payment found". Built per PRD §9.3. One line per item:

- Missing: `match()` returned `noPaymentFound` for everything. Now implements steps A (reuse: used TID, reused image), B (same-network TID: fulfilled → 4, claimed by another check → 5, amount mismatch or unreadable → 7 `TID_AMOUNT_MISMATCH`, else 1), C (composite: amount + exact case-insensitive name + digits rule + inclusive time window; 1 unclaimed → 2 with hold above the ceiling, 2+ → 3, claimed → 5, fulfilled → 4) and D (before setup or past lookback → 6, else 7), in strict order.
- Purity: `lib/matcher/matcher.dart` (about 190 lines) imports only `core/models` and `core/names`; no I/O, clock, randomness or Flutter. Added `matcher/` to the domain set in `architecture_test.dart`, so that is enforced.
- No TID can never be green: verdict 1 is only reachable inside step B, which requires a non-null TID.
- Determinism: payments are sorted by id first, so caller order cannot change the verdict.
- Added optional `selfCheckId` (not in PRD §9.2's signature): without it "claimed by a *different* check" cannot be decided, and a re-run would flag a check's own image hash and used receipt against itself. Listed under Decisions for Ali to confirm.
- Tests: 15 in `test/matcher/matcher_test.dart` covering all 7 verdicts, both variants of verdict 7 (not found / amount mismatch), no-TID-never-green, exact names (one letter off, masked, missing), digits, window edges (inclusive; 1 ms beyond; no receipt time), ceiling boundary, stable candidate order, claimed/fulfilled composite, both "before setup" triggers and their boundaries, and a 3,000-case property test (fixed seed) for determinism and the PRD §9.3 invariants.
- Verification: `flutter analyze` clean; `flutter test` all passing (see counts in the summary).
- Deferred: PRD §16.2 scenarios 19-21 (confirm, re-use, link-then-conflict end to end) involve actions and DB transactions, which belong to the state module.

**Module 4: matcher — DONE**

---

## 5. screenshot OCR

`OcrService` returned `''` and `ReceiptExtractor` returned an empty `ReceiptFields` for everything, so the module was missing. Built per PRD §8. One line per item:

- Missing extractor: `ReceiptExtractor` is now rules-driven (`receipt_rules.json`) and conservative. Network by keyword (one hit only; none or several falls back to every network's labels and flags several), TID / amount / payer name / payer digits by label on the same or the next line, time by the rule's `date_formats`. A field with more than one different value is left null and listed in `ambiguous`; a TID in there is "Couldn't read the transaction ID clearly". `fastPath` = amount plus TID or name, as in PRD §8.4.
- Balances: any line mentioning a balance is never read, so an account balance on a receipt cannot become the amount (PRD §12.1).
- Missing OCR engine: `OcrEngine` interface (pure) with `MlKitOcrEngine` (Latin, bundled model) as the only implementation. `ScreenshotReader` does OCR → extract → SHA-256 and returns fields and hash only; an OCR crash becomes `ocrFailed` (no exception, nothing logged).
- Purity: everything except `mlkit_ocr_engine.dart` and `receipt_rules_loader.dart` is in the domain set of `architecture_test.dart` (no Flutter, drift, `dart:io`).
- Split `receipt_rules.dart` (was parsing JSON and calling `rootBundle` in one class): pure model plus a separate loader. Deleted the `OcrService` stub.
- Privacy: extraction and reading objects print `redacted`; OCR text exists only as locals inside `extract`/`read`.
- **Package added: `google_mlkit_text_recognition` 0.17.1** (with `google_mlkit_commons`). Why: PRD §4 names it as the OCR engine; it is the on-device Latin recogniser with a bundled model.
- **Found and fixed: that package's telemetry library (`transport-backend-cct`) added `INTERNET` and `ACCESS_NETWORK_STATE` to the release manifest**, breaking PRD §12.6 and DECISIONS D1. Both are now removed in `AndroidManifest.xml` (`tools:node="remove"`); the merged release manifest no longer has them. Asserted in the existing `manifest queries match the allowlist exactly` Kotlin test. When licensing lands, replace the INTERNET removal with a plain `<uses-permission>`.
- Temp file: ML Kit reads encoded images from a file path, so the engine writes the bytes to a randomly named temp file and deletes it in `finally` (PRD §8.1: don't persist the image). Listed under Decisions for Ali to confirm.
- Fixtures: added 3 PLACEHOLDER OCR fixtures (balance shown, two TIDs, two amounts) and 1 WhatsApp-compressed style fixture to `receipt_fixtures.json`.
- Tests: 5 in `test/check/screenshot_ocr_test.dart` (all fixtures; never-guesses/balance/ambiguity/masked; time parsing and offset; reader + hash + OCR crash; fast path, network detection, shipped rules). Plus one assertion added to an existing Kotlin test.
- Time zone: the receipt's printed time is read as device-local, default +05:00 (Pakistan, no DST); the caller can pass the real offset.
- Verification: `flutter analyze` clean; `flutter test` 264 passed; `:app:testDebugUnitTest` and `:app:processReleaseMainManifest` BUILD SUCCESSFUL.
- Deferred: running ML Kit on a device (needs the share/gallery flow, state module); real receipt formats come from the field test (PRD §15).

**Module 5: screenshot OCR — DONE**

---

## Module 6: licensing (simple license-key version, replaces PRD §13 Play Billing + free-quota server)

Verdict: missing → built. Scope was changed by the owner: license keys sold and issued by hand instead of Google Play Billing and the weekly free-quota server.

- **App (`lib/billing/`)**: `plan_token.dart` (offline Ed25519 verify: signature, `kid`, package, install, type, `exp`; public keys split and joined at runtime; rotation via several `kid`s), `trusted_clock.dart` (max of device clock, newest ledger/check time, token `iat`; persisted, never moves back), `install_id.dart` (random 128-bit, secure storage), `license_manager.dart` (activate, silent refresh when the token is over 24 h old with a 1 h retry throttle, revoked/expired handling), `plan_gate.dart` (`canStartCheck`, `canViewPayments`, `recordCountedCheck`; 5 free checks per Monday-00:00-PKT week), `license_client.dart` (the only networking file; one host, HTTPS only, body exactly `{key, installId}`), interfaces `license_api.dart`, `secret_store.dart`.
- **Storage**: `free_usage(week_start PK, used)` via schema v3 migration (`createTable`, no drop). `deleteAll()` does not touch it. The license key and token live in secure storage, not the DB.
- **State/UI**: `plan_providers.dart` now backed by the gate; silent refresh on start and resume (AppShell). New "Enter license key" screen. Paywall has no price, no purchase or restore button. Settings row "License" shows status and "Valid until <date>". Pro screen shows expiry.
- **Server (`server/`)**: Cloudflare Worker + KV. `/v1/activate`, `/v1/refresh`, `/admin` (Basic auth with `ADMIN_SECRET`, create/list/revoke/unbind). Keys stored as HMAC only; secrets only in `wrangler secret`; no request logging; 20 failed key tries per IP per hour then `rate_limited`. Deploy steps in `server/README.md`.
- **Manifest**: `INTERNET` is now declared (licensing needs it); `ACCESS_NETWORK_STATE` stays removed. New `network_security_config.xml` trusts no CA except for `workers.dev`, so ML Kit's usage reporting (Java networking) cannot connect anywhere else. Dart's own HTTP client is unaffected and is limited to `licenseServerUrl`. Kotlin manifest test updated to match (stricter, not weaker).
- **Tests (9 new)**: `test/billing/licensing_test.dart` (4: token verifier against a token produced by the server's own signing code; gate and weeks; license lifecycle; `free_usage` migration + survives delete-all), `test/architecture_test.dart` (2: only `license_client.dart` uses the network with exactly `{key, installId}`; billing imports nothing from ledger/check/matcher/demo/db), `server/test/license.test.ts` (3). `database_test.dart` schema version 2 → 3. `ui_layout_test.dart` Paywall constructor updated for the new parameter.
- **Package added**: none in the app (`cryptography` and `flutter_secure_storage` were already there). Server dev dependency: `wrangler`.
- Verification: `flutter analyze` clean; `flutter test` 270 passed; server `npm test` 3 passed; `:app:testDebugUnitTest` OK; merged release manifest has INTERNET and no ACCESS_NETWORK_STATE.
- Deferred: call sites for `PlanGate.canStartCheck()` before OCR (share intake, gallery, Check button, review form), `recordCountedCheck()` when a counted check is stored, and Payments rows using `canViewPayments()` → state module (7), since the check flow does not exist yet. `PlanGate` is ready. No on-device run of activation yet (needs a deployed Worker).

Decisions for Ali to confirm (module 6):
1. **Google Play payments policy.** Selling Pro with license keys outside Google Play Billing, for an app distributed on Play, is likely not allowed for digital features (PRD §12 says "Pro sold only through Google Play Billing"). The app now shows no price, payment link or "buy" text, which keeps it neutral, but Play may still reject the model. Safest options: sideload/direct distribution, or Play Billing later.
2. **Free checks are only enforced on the phone.** The PRD's per-phone server record is gone, so clearing app data or reinstalling resets the weekly free count (Delete all data does not). Say so if you want a server-side free quota back.
3. **PRD §13.6 token storage**: tokens are kept in secure storage, not a `plan_tokens` table (billing may not import the DB).
4. **Delete all data keeps the license** and the install ID; the PRD said plan tokens are deleted.
5. **7-day tokens, refreshed daily** (the PRD had 7 days only in week one and 30 days after). A phone offline for more than 7 days loses Pro until it is online once.
6. **Network lock-down** via `network_security_config.xml` is untested on a device; if the license host is not under `workers.dev`, add the domain there.
7. `licenseServerUrl` and the public key are placeholders until you deploy; until then Pro cannot be switched on and nothing is sent.

**Module 6: licensing — DONE**

---

## Listener health, tracking gaps, silent-wallet hint

- **Detect (start and resume)**: `TrackingMonitor` (`lib/state/tracking_providers.dart`) reads the native status each time AppShell refreshes. Kotlin now reports `connected` (service bound) as well as `enabled` (access on). Access on but not bound → `requestRebind` (new bridge method, `PaidCheckListenerService.requestRebind`), wait 2 s, read again. The service already requested a rebind itself on disconnect.
- **Home**: the red "PaidCheck isn't listening" card shows when access is off OR the service could not be restarted (different wording, button "Turn access back on" / "Open notification settings", both open the system settings). No alarm while the first check is running.
- **Gaps in the DB**: new `tracking_gaps(id, start_at, end_at)` (schema v4 migration, `createTable`). Gap starts at the reported disconnect; if the listener died silently, at the last proof of life (connect, payment seen, or the app seeing it healthy); with no evidence, at "PaidCheck set up". Closes at the reconnect time. A down-and-back-up the app did not witness is recorded afterwards from the native timestamps (only the latest such stretch is known). Kept 180 days, cleared by Delete all data.
- **Matcher**: `match(..., gaps:)`. Only at step D: a receipt whose time ± match window touches a gap → Predates Ledger with new reason `TRACKING_GAP` (verify manually). A recorded payment still wins (steps A to C run first). Verdict screen uses its own title/subtitle for this reason ("Can't be checked here").
- **Silent wallet hint**: Home note when an enabled wallet that has posted before has no payment for 3+ days ("No payments from JazzCash for 3 days or more…"). A wallet that never posted is not reported.
- **Tests (4)**: `test/tracking/tracking_test.dart` (gap planner + monitor with rebind; matcher gap cases incl. window edges; v3→v4 migration + repository + retention + delete-all; silent wallets). `database_test.dart` schema version 3 → 4. `core/tracking.dart` added to the domain purity list.
- Verification: `flutter analyze` clean, `flutter test` 274 passed, Kotlin unit tests and release compile OK. Not run on a device: rebind and the `connected` flag need a real phone (revoke access, force-stop, battery kill).

Decisions for Ali to confirm:
1. A gap makes a receipt "Predates Ledger" if it overlaps the match window around the receipt time (safer than only the exact time). A receipt without a time is judged on the last match window up to now.
2. An over-long gap (listener dead for days) sends every receipt from those days to "verify manually", by design.
3. Gaps are only written when the app is opened or resumed; the exact start of a silent kill is the last proof of life, so the gap can be longer than the real outage, never shorter.
4. The matcher change is limited to the new `gaps` parameter at step D; the check flow (module 7) must load `TrackingGapRepository.all()` and pass it in.


## Module 7: check flow end to end

Share/gallery → `PlanGate.canStartCheck()` → OCR → review form (only when needed) → matcher (with tracking gaps) → verdict → action. Uses the existing repositories, matcher, reader and gate; the only new abstraction is `TransactionRunner` (PRD §9.4: each action is one DB transaction).

- **Intake (Kotlin)**: `ShareActivity` (own task, `excludeFromRecents`, `singleTask`, route `/share-check`, `image/*` for SEND and SEND_MULTIPLE) and `HostChannels` (`com.paidcheck/share`: `getSharedImage`, `pickImage`, `finish`; `com.paidcheck/window`: `setSecure`). Bytes are read the moment they are shared, handed over once, never written. Gallery uses the system picker (ACTION_GET_CONTENT): no storage permission. Not an image / unreadable / too large (20 MB) come back as error codes.
- **Dart behind interfaces**: `lib/bridge/host_port.dart` (`ImageSource`, `ScreenSecurity`, `ShareHost`).
- **`lib/check/check_flow.dart`**: `begin` (gate, then OCR), `submit` (match, store, count, freeze on conflict), `recheck` (drain inbox, re-run on saved fields, free), `outcome`. `check_evaluator.dart` is the one place `match()` is called (ledger, used receipts, prior checks, gaps, settings).
- **Counting (PRD §8.4, §13)**: every new check on the free plan is stored `counted = true` and records one free use; Pro stores `counted = false`; Check again never counts; editing after a verdict is a new check with `parent_check_id` and goes through the gate again.
- **Actions (`lib/actions/`)**: Claim & Lock (and Owner: pick the payment), Mark Fulfilled (hold-dispatch needs `ownerConfirmed`), Log TID (refused without a TID), Reject, Unlink, Resolve Conflict. Each runs in one transaction and re-runs the matcher first; if the verdict changed it stores the new verdict, changes nothing else, and reports `ActionAborted`. Verdict 5 freezes both checks and creates the `conflicts` row.
- **Screens**: `CheckFlowScreen` (reading → review → verdict → order confirmed), `ShareCheckRoot`, `verdict_data_builder.dart`. Verdict screen: `SecureScope` (FLAG_SECURE on show, cleared on exit, reference-counted), no share/export, "Edit details" link ("Editing starts a new check (N left this week)" on free). Payments also `SecureScope`; rows render only for Pro (locked card otherwise). History detail can Unlink a claimed order (Owner PIN).
- **Tests (8)**: `test/check/check_flow_test.dart` (6: gate/counting/limit; all verdicts through the real flow incl. review form and tracking gap; actions; abort and rollback; Check again and edit; conflict freeze and resolve) and `test/check/check_ui_test.dart` (2: verdict screens + FLAG_SECURE + no share; Payments Pro gating). Extra assertions added to the existing Kotlin manifest test for ShareActivity and no storage permission. `database`-backed tests use the real repositories on in-memory drift.
- Verification: `flutter analyze` clean; `flutter test` 282 passed; Kotlin unit tests, release compile and release manifest merge OK. NOT run on a device: share from WhatsApp, the picker, FLAG_SECURE and ML Kit have only been compiled, not exercised.

Deferred / for Ali to confirm:
1. **Sharing Shortcut** ("Check with PaidCheck" at the top of the share sheet, `ShortcutManagerCompat`) and the one-time "Pin it" tip are not built.
2. **Re-evaluating open checks after new payments arrive** and the "A waiting check now has a result" banner (PRD §7.4) are not built; Check again does it on demand.
3. A third order on an already-conflicted payment is frozen without its own `conflicts` row (the repository allows one open conflict per payment).
4. `check_flow_screen.dart` is 326 lines and `verdict_screen.dart` 420 (already over before): splitting belongs to the UI-screens module.
5. Two Flutter engines can run at once (main app + share task); both open `paidcheck.db` (WAL), as the PRD architecture implies.
6. Free-limit message uses the paywall screen ("You've used this week's 5 free checks") rather than a separate message screen.

**Module 7: state management / check flow — DONE**

---

## Free checks counted on the server

- **Worker**: `POST /v1/free-check {deviceKey, installId}` (`server/src/free.ts`). KV record `free:<weekStart>:<HMAC(deviceKey)>`, max 5 per Pakistan week (Monday 00:00 UTC+5, server clock), kept 8 weeks. Raw device key never stored. Malformed bodies get 400. `/admin` has a "Free checks" table (week, phone hash, used/5, last install, last used) and a this-week total (`GET /admin/api/free`).
- **Device key**: `DeviceKey.kt` = `sha256("paidcheck-device-v1:" + ANDROID_ID)` hex via the `deviceKey` bridge method.
- **App**: `PlanGate.authorizeNewCheck()` replaces `canStartCheck`/`recordCountedCheck`. Pro: allowed with no network. Free: the server is asked first, before OCR; `ok` allows, `limit_reached` shows the paywall, no answer (offline, rate-limited, no device key) shows "Connect to the internet to use free checks." and reads nothing. `free_usage` is now only a display mirror (the server's count can raise it, never lower it). Entry points that ask: `CheckFlow.begin` (share and gallery) and `CheckFlow.startEdit` (editing a verdict is a new check); `submit` and Check again never ask.
- **Network**: `license_client.dart` has three bodies, now enforced by the architecture test: `{key, installId}` twice and `{deviceKey, installId}`.
- **Tests**: new: `server/test/license.test.ts` free-check test; `DeviceKeyTest.kt`. Rewritten for the new rules (old behaviour no longer exists): `licensing_test.dart` gate test, `check_flow_test.dart` test 1 (and test 5 now calls `startEdit`), architecture network-boundary test. Totals: Dart 282, server 4, Kotlin unit tests green.
- Consequences/notes for Ali: (1) until the Worker is deployed and `licenseServerUrl` is set, free users cannot start any check (Pro by key needs the server too); on a dev phone use a Pro key from a deployed dev Worker. (2) A check started and abandoned before the verdict has still used its free check. (3) `docs/data_safety.md` and `docs/privacy_policy.md` still say no data leaves the phone; they must be updated to declare the hashed device ID and install ID sent to the license server before release. (4) Factory reset changes ANDROID_ID and so gives a new five (accepted, PRD 13.8).

---

## Module 8: UI pass — DONE (not committed)

**Was wrong**
- `PaidCheckBridge` was one static class doing five jobs; UI, state and `core/allowlist.dart` called it directly.
- Over-300-line files: onboarding_screens (890), home_screen (485), notification_simulator_screen (445), verdict_screen (420), check_flow_screen (337), settings_screen (315), design_gallery (385).
- `openBatterySettings` was a stub that returned `true` and opened nothing, so "Open battery settings" in onboarding and Settings did nothing.
- Onboarding copy said "nothing is uploaded" / "Uploads anything — it all stays on this phone", and the privacy docs still described the old no-server, Play Billing app. Both contradict the license server.

**Changed**
- Bridge split into `listener_port` (ListenerAccess, NativePolicy), `device_port` (DeviceInfo, PhoneSettings), `simulator_port`, plus the existing `inbox_port` and `host_port`, over one `channel.dart`. Providers live in `state/platform_providers.dart`; `loadWalletApps` takes a callback so `core/` no longer imports the bridge.
- Splits: onboarding (6 files + a barrel), home (3), verdict (body, actions), simulator (presets, result card), check flow (support), settings (actions, dev tools, About), gallery demos. All now under ~300 lines (check_flow_screen is 301).
- Settings: Privacy policy row, About row showing the app version, About screen (what goes online). The version comes from a new native `appVersion`, so no new Dart package.
- Onboarding: native `openBatterySettings` now opens the battery-optimisation list (App info fallback); new `openAppInfo`; "Allow restricted settings" hint with an Open App info button on the notification-access page; Tecno, Infinix and itel have their own labels.
- Docs: `docs/privacy_policy.md` and `docs/data_safety.md` rewritten to declare license key, install ID and hashed device ID going to the license server, and that payment data never leaves the phone.

**Tests added (5)**: battery guide brands; restricted-settings hint; Settings rows and About; bridge/size structure; privacy docs match the client. Total now 294, analyze clean, debug APK builds.

**Deferred**
- Figma comparison: the Figma tools need a file key and only the file name ("PaidCheck — App UI v1") is in the repo. Not done.

**Decisions for Ali to confirm**
- `server/src/crypto.ts` says installs are stored only as HMACs, but `license.ts` and `free.ts` store the raw install ID. The docs follow the code. Hash it on the server, or keep and disclose (as now).
- Play has no category for a license key; "Device or other IDs" is used in `docs/data_safety.md`.
- The privacy-policy and source-code links in `AppLinks` are still empty, so those rows say "isn't published yet".