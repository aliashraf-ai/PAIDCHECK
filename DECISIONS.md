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

---

## D12: Release gate replaced by the generic extractor; no placeholder rules

**Context:** PRD §7.3 says the release build refuses to listen to a package whose rules are all `PLACEHOLDER` and hides it from the wallet-apps screen (also §0.3, §11 and the §16 M8 / §19 checklist lines about "no `PLACEHOLDER` rules").

**Decision (by instruction):**
- All `PLACEHOLDER` notification rules are deleted. `notification_rules.json` holds only `VERIFIED` rules (JazzCash Raast credit and Raast outgoing reject, NayaPay credit); Easypaisa, SadaPay, Meezan and HBL are listed with no rules.
- Every supported wallet is listened to in every build once the owner enables it. The deny list (SMS, messaging, email) still comes first.
- A notification no verified rule reads goes to the generic extractor (`generic_rules.json`). For a package with **no** verified rule the reading is **amount and sender name only**: never a TID or account digits, on the app's own network, and no name means no payment. So it can match by amount and exact name (at best Likely) and can never be Verified. A package with verified rules keeps TID and digits for the formats they do not cover.
- A rule must be `VERIFIED` to run; any other or missing status is ignored. The wallet-apps screen shows all six wallets in release.

**Why it is safe:** a wrong reading can only make a payment fail to match, not match wrongly: matching needs the exact name and amount, and Verified needs a TID that these readings never carry.

**Status: approved** (2026-10-29).

**Follow-up:** the PRD §7.3 / §19 wording above is now out of date. These four wallets are read from guessed formats until real samples are added as verified rules.

**Date:** 2026-10-29
---

## D13: Re-posted notifications without a TID are one payment; notification screenshots are not checked

**Context:** PRD §6.1 keys a payment without a TID on package, amount, name and post time. Android can re-post a notification with a new post time, so a NayaPay credit (no TID) could be stored twice and give "2 payments look the same" (SCENARIO_REPORT.md). A screenshot of a wallet notification is also not a payment receipt.

**Decision (by instruction):**
- `insertIfNew` treats a draft with no TID and a sender name as a duplicate when the same package, amount and name (no TID) is already stored within 2 minutes (either side). Payments with a TID keep the `package|tid` key; payments with no name are not merged.
- A shared screenshot whose text matches a shipped wallet notification rule (credit or reject) is not checked: the person is told "This looks like a notification, not a payment receipt". The free check is already spent by then (the gate runs before OCR, §8.1).
- A labelled receipt name ends at a full stop, except after an initial or a title ("M.", "Mr.").

**Why it is safe:** the first can only merge two real payments of the same amount from the same name within 2 minutes (the second order would then find no payment); the second and third only make a reading fail to match.

**Date:** 2026-10-29

---

## D14: The generic reader is phrase-based

**Context:** The generic extractor was template-shaped: any of "sent", "paid" or "balance" anywhere rejected a message, so NayaPay's second template ("X sent you Rs. 2. Go ahead, check that balance.") was dropped.

**Decision (by instruction):** direction is read from phrases, in either word order, from `assets/rules/generic_rules.json` (shared by Dart and Kotlin). Incoming: received, credited, got ("you've got"), deposited, "X sent you", "X paid you". Ignored: "sent to", "you sent", "paid to", "you paid", debited, deducted, "transferred to", OTP, bill, and balance statements ("balance is", "available balance", "current balance"). A message that only mentions "balance" is read. The name is the capitalised words after "from" or before "sent you" / "paid you". Gmail and other email apps stay on the deny list, before any reading.

**Limit:** a notification title without punctuation directly before the name ("NayaPay Test Name sent you ...") is read as part of the name, which fails safe (no match).

**Date:** 2026-10-29

---

## D15: Release signing, version and backup rules

**Context:** the release build used the debug key. PRD §19.1 wants a release signed with its own key, and §12.9 wants nothing backed up or transferred.

**Decision:**
- The release key lives outside the repository: `~/.paidcheck-signing/key.properties` and `paidcheck-release.jks` (or the folder in `PAIDCHECK_SIGNING_DIR`). `android/app/build.gradle.kts` reads it. Without it the release build falls back to the debug key, so an unsigned-by-us build cannot pass as shippable. `*.jks`, `*.keystore`, `key.properties` and `/release/` are git-ignored. **Back the keystore up**: if it is lost, an update to an installed app is impossible.
- The first release is **v1.0.0** (build 1), from `pubspec.yaml`. The APK is copied to `release/PaidCheck-v1.0.0.apk`.
- `android:dataExtractionRules` (Android 12+) and `android:fullBackupContent` (older) exclude every domain from cloud backup and device-to-device transfer, on top of `allowBackup=false`.
- `minSdk` is 26, so the adaptive icon (`mipmap-anydpi-v26`) is the only launcher icon; the Flutter default PNGs are removed.
- **R8 is off in release** (`isMinifyEnabled = false`, `isShrinkResources = false`). With it on, the release build's ML Kit text recognizer failed to start (a `NullPointerException` in the recognizer's constructor, seen in logcat from the phone) and no receipt was read, in debug it worked. Without R8 the optional-script-pack `-dontwarn` rules are not needed either, so `proguard-rules.pro` is gone. The earlier "Couldn't open that image" in an emulator test was a separate matter (a `file://` share with no read grant).

**Date:** 2026-10-29

---

## D16: Manual-verify state for a receipt that shows no sender

**Context:** the exact-name rule cannot run when the receipt has no readable sender name (for example the NayaPay Raast receipt with "Additional Information" collapsed).

**Decision (by instruction):** with an amount and a printed time but no name, and exactly one unclaimed payment of that exact amount within 10 minutes (either side, inclusive), the verdict stays **No payment found** with the reason `SENDER_NAME_MISSING` and that payment attached. The screen is orange (never blue or green), shows the payer, amount and time big, a sentence naming the payment, and an "Ask buyer to resend" button that copies one English and Urdu message. The owner can link the payment only after a bank-app confirmation and the PIN; the link keeps the orange verdict and Confirm order still works. Zero or several fits keep the current verdicts. This is the eighth presentation of verdict 7, not an eighth verdict.

**Date:** 2026-10-29
