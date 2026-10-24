# PaidCheck — Design Decisions Log

Decisions made where the PRD was ambiguous, per §0.6 (pick the most conservative option).

---

## D1: INTERNET Permission in Manifest

**Context:** PRD §12.6 states the goal is shipping without `INTERNET` permission. In Milestone M1, `android.permission.INTERNET` is completely omitted from `AndroidManifest.xml`. If future Google Play Billing requires it in M7, that will be re-evaluated and isolated.

**Decision:** Zero network permissions in `AndroidManifest.xml` for M1.

**Date:** 2026-10-20

---

## D2: Drift Schema and Typing

**Context:** PRD §4 specifies Drift with WAL mode and §6 defines tables and enum statuses.

**Decision:** Dart `enum`s are used for `PaymentNetwork`, `PaymentStatus`, `CheckStatus`, `VerdictCode`, `UsedReceiptSource`, and `ConflictResolution`, stored using Drift's `textEnum<T>()` mapping. WAL mode and `PRAGMA foreign_keys = ON;` are enabled during database setup. Foreign keys are mapped with `.references()`.

**Date:** 2026-10-20

---

## D3: Package Name Configuration

**Context:** Flutter project package name is `com.paidcheck.app` (minSdk 26, targetSdk 35) per M1 specifications.

**Decision:** Updated namespace and applicationId in `android/app/build.gradle.kts` and Kotlin source paths to `com.paidcheck.app`.

**Update 2026-10-27:** `compileSdk` and `targetSdk` raised from 35 to 36. PRD v2.0 §4 requires `targetSdk 36`, and `url_launcher_android` (privacy-policy and profile links) needs `compileSdk` 36.

**Date:** 2026-10-20

---

## D4: Rule File Shape Validation on Startup

**Context:** PRD §16 M1 item 6 requires loading and validating rule files shape on startup on both Flutter and Kotlin sides.

**Decision:** Implemented `RulesValidator` in Dart and `RulesLoader` in Kotlin. Both verify the presence of top-level version numbers and expected data arrays/maps (`packages` for notification rules, `networks` for receipt rules) on app startup.

**Date:** 2026-10-20

---

## D5: Debug-Only Testing Architecture via Android Source Sets

**Context:** PRD §16 M2.6 requires debug-only testing support (Simulator screen and rules for `com.android.shell` and `com.paidcheck.app`) to be absent from release builds, explicitly specifying a debug source set or flavor rather than a runtime flag.

**Decision:** Used Android Gradle source sets `src/debug` and `src/release`:
- `src/debug/kotlin/com/paidcheck/app/DebugConfig.kt` and `DebugSimulator.kt` contain the debug allowlist, rule injection, and system notification posting logic.
- `src/release/kotlin/com/paidcheck/app/DebugConfig.kt` and `DebugSimulator.kt` contain empty stubs with `DEBUG_ALLOWLIST = emptyMap()` and no-op methods.
- `src/debug/AndroidManifest.xml` declares `POST_NOTIFICATIONS`; `src/main/AndroidManifest.xml` has no notification posting permissions.
- In Dart, the Simulator UI card is wrapped in `if (kDebugMode)`, enabling the Dart compiler to tree-shake and strip simulator code in release mode.

**Date:** 2026-10-21

---

## D6: Dynamic Network Mapping for Multi-Rule Debug Packages

**Context:** `adb shell cmd notification post` posts notifications under package `com.android.shell`. In debug mode, this single package needs to match rules for multiple distinct financial networks (JazzCash, Easypaisa, SadaPay, etc.).

**Decision:** Rules in `DebugConfig` retain an explicit `"network"` property per rule. In `NotificationParser.kt`, `rule.optString("network", packageNetwork)` resolves network dynamically so each matched rule accurately populates the corresponding network rather than a generic shell/simulator network.

**Date:** 2026-10-21

---

## D7: Safe Named Group Extraction in Kotlin Regex Parser

**Context:** Java/Kotlin regex engines throw an `IllegalArgumentException` when querying a named capture group that was not defined in the compiled pattern (unlike Dart which returns `null`). Some bank rules don't define optional groups like `digits`.

**Decision:** Implemented `optGroup(match, groupName)` in `NotificationParser.kt` which catches `IllegalArgumentException` and returns `null` for groups not present in a given pattern.

**Date:** 2026-10-21

---

## D9: UI follows Figma "App UI v1"; PRD wins on copy

**Context:** PRD §10.3 says the Figma frames are the layout source and the PRD wins where text differs.

**Decision:** Layout, spacing and colour follow the Figma frames. Copy follows PRD §9–§10 where they differ:
- Home/History status chip for an open check says **Waiting** (Figma Home says "Rechecking").
- "Matching against your **payments**" (Figma: "your ledger"), per the §10.1 word list.
- V7b subtitle says "a **different** amount" (Figma: "bigger").
- The V7b note under the compare card reads "The amount on the screenshot is different. Ask the buyer to send the receipt again." Figma's "This usually means the screenshot was edited." was dropped because §9.1 says never accuse the buyer.
- Paywall feature list follows §10.2 item 12 (Figma's "Supports an independent developer" row is not shown).

**Date:** 2026-10-27

---

## D10: Value-limit slider range

**Context:** Figma's slider runs Rs 1,000–20,000; PRD §11 allows Rs 0–1,000,000.

**Decision:** The slider uses Figma's Rs 1,000–20,000 in steps of Rs 500. If the stored value is above 20,000 the slider's maximum grows to that value so it is never silently clamped.

**Date:** 2026-10-27

---

## D11: Screens with no Figma frame or no backend yet

**Decision:**
- H3 ("Share from WhatsApp") is the Android system share sheet; nothing to build in Flutter.
- Verdict screens only report intent (`VerdictAction`); the DB actions of §9.4 are performed by the check flow (M4/M5).
- Billing buttons show a snackbar until M7; `planProvider` always reports the free plan until signed plan tokens exist.
- Link targets (demo video, source code, LinkedIn, privacy policy) are empty constants in `core/app_links.dart`; the UI says the link isn't published instead of opening anything.
- Check "Activity" on the detail screen is derived from `created_at` / `last_evaluated_at`; there is no event table.

**Date:** 2026-10-27

---

## D8: Ingestion Deduplication and Ack Ordering

**Context:** PRD §7.4 specifies draining `pc_inbox.db`, inserting into Drift `ledger_payments` with deduplication, and acknowledging rows only after the insert commits.

**Decision:** In `InboxIngestor.dart`, the drain transaction executes `INSERT ... ON CONFLICT(dedupe_key) DO NOTHING` in Drift. Only after the batch insert resolves successfully are the inbox row IDs sent to native `ackInbox` to be purged from `pc_inbox.db`.

**Date:** 2026-10-21
