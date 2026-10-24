# PaidCheck — Product Requirements Document

**Version:** 2.0 (22 Oct 2026) — supersedes all earlier versions
**Owner:** Ali Ashraf Khokhar · **Platform:** Android (Flutter + Kotlin) + a small license server · **Distribution:** Google Play (public release is required)
**Status:** Ready to build from an empty repository

---

## 0. Instructions for the coding agent

Read this whole document before writing any code. Then:

1. **Start from an empty repository.** Do not reuse code from earlier attempts.
2. **Follow the build plan in §17 in order.** Each milestone has acceptance criteria. Don't start the next milestone until the current one passes. At the end of each milestone, paste the **raw** output of `flutter analyze`, `flutter test`, the Kotlin unit tests and (from M7) the server tests — not a summary — then stop and wait for the owner.
3. **Never invent wallet/bank notification or receipt formats.** Real formats come from the field test (§15). All parsing is driven by rule files (§7.3, §8.3). Until real formats arrive, fixtures are synthetic and marked `PLACEHOLDER`. Adding real formats must only need rule + fixture edits, never code changes.
4. **The matcher (§9) is the product.** Implement it as a pure, deterministic Dart function with no I/O, and cover every case in §16.2 before building UI on top of it.
5. **Privacy (§12) and licensing (§13) rules are hard requirements.** If a task seems to need raw notification text to be stored, logged, printed or sent, stop and leave a `// TODO(privacy):` note instead. Never weaken a gate in §13 to make something easier.
6. **Out of scope (§2.2) means not even partially.** The only network code allowed is the token exchange with the PaidCheck license server (§13).
7. **UI source of truth:** the Figma file "PaidCheck — App UI v1" (screens listed in §10.3) plus the tokens in §10.4. All user-visible text follows §10.1 exactly.
8. When something is ambiguous, pick the most conservative option (fewer green verdicts, less data sent, stricter gate), record it in `DECISIONS.md`, and continue.
9. Items tagged **[FAST-FOLLOW]** are built after the public launch (§19.6). Everything else is required for launch.

---

## 1. Overview

### 1.1 Problem
Pakistani social sellers (home bakers, Instagram boutiques, gift shops, salons) take 15–50 small advance payments a day through JazzCash, Easypaisa and bank transfers (Raast/IBFT). Buyers send a payment screenshot on WhatsApp. Checking each one means opening the wallet or bank app, which:
- is slow,
- exposes the owner's balance and login to any assistant who handles orders,
- doesn't catch **edited/fake** screenshots or **reused** screenshots (one real receipt sent for two orders).

### 1.2 Solution
PaidCheck runs on the shop's business phone and:
1. Reads **incoming-payment notifications** from selected wallet/bank apps (Android `NotificationListenerService`), extracts only *amount, transaction ID, sender name, sender digits, time*, and stores them in a private on-device ledger ("Payments").
2. Accepts a buyer's screenshot shared from WhatsApp, reads it with on-device OCR (ML Kit), and matches it against the ledger.
3. Returns one of **7 verdicts** in about 2 seconds, and remembers which payments and screenshots were already used, so they can't be used twice.

Staff can check payments without opening wallet apps or seeing balances.

### 1.3 Platform choice
Android only (iOS doesn't allow reading other apps' notifications). Distribution is **Google Play only**: Play Protect blocks sideloaded installs of apps that declare notification access, and Android 13+ restricts notification access for sideloaded apps.

---

## 2. Scope

### 2.1 In scope (v1)
- Notification ledger: listener, allowlisted packages, consent gate, rules-driven parser, on-device storage
- Screenshot check: WhatsApp share intake, gallery pick, OCR, field extraction, review form when needed
- Matching: same-network TID match + cross-network composite match; 7-state verdict engine
- Order actions: confirm order, link payment, mark as used, reject, check again, unlink, conflict resolution (owner)
- Owner PIN for owner-only actions
- Onboarding: trust, prominent disclosure + consent, notification access, wallet apps, battery guide, business-phone checklist, owner PIN
- **Demo mode** with sample data (needed for Play review and marketing, §10.5)
- Settings (matching rules, wallet apps, PIN, language, privacy & data, subscription)
- English UI; Urdu for verdict screens (§10.1)
- Free tier (5 checks per phone per week) + Pro subscription via Google Play Billing
- License server (Cloudflare Worker): verifies Pro purchases, issues signed offline licenses and weekly free-check tokens, handles refunds
- Release to Google Play (§19)

### 2.2 Out of scope (v1) — do not build
- Firebase of any kind (Auth, Firestore, Realtime DB, FCM, Crashlytics, Analytics)
- Any analytics, crash-reporting or ads SDK
- Counter Mode / second paired phone / voice announcements
- Any backend other than the license server; no cloud sync; no user accounts or login
- iOS
- Reading SMS or SMS-app notifications
- Sharing/exporting verdicts as images or proof
- Fuzzy name matching
- COD e-commerce flows

---

## 3. Users and usage context

| Persona | Description | Key need |
|---|---|---|
| **Owner** | Runs the shop, owns the wallet/bank accounts, sets up the business phone. | Staff can't be fooled and can't see balances. |
| **Assistant** | Handles WhatsApp orders on the business phone. Not trusted with wallet access. Often more comfortable in Urdu. | A fast, unambiguous "go ahead / don't deliver yet" answer. |

**Deployment model:** PaidCheck runs on the shop's WhatsApp Business phone. Wallet/bank apps on that phone are app-locked and "hide sensitive notification content on lock screen" is on. The assistant shares screenshots from WhatsApp into PaidCheck and acts on the verdict. Owner-only actions need the Owner PIN.

---

## 4. Platform and tech stack

| Area | Choice |
|---|---|
| App framework | Flutter (latest stable), Dart null-safety |
| Native layer | Kotlin: notification listener, parser, native inbox DB, share activity, Play Integrity, device key |
| SDK levels | `minSdk 26` (Android 8.0), **`targetSdk 36` (Android 16)** — required by Google Play for new apps since 31 Aug 2026. Handle Android 16 behaviour changes for apps targeting 36 (edge-to-edge is enforced; predictive back). |
| Local DB (Dart) | `drift` (SQLite), WAL mode, versioned migrations |
| Native inbox DB | Android `SQLiteOpenHelper`, separate file, Kotlin-owned |
| OCR | `google_mlkit_text_recognition`, Latin script, **bundled** model (no model download) |
| Share intake | Native `ShareActivity` (a `FlutterActivity` subclass) in its own task (§8.1). Do **not** use `receive_sharing_intent`. |
| State management | Riverpod |
| Billing | `in_app_purchase` (Google Play Billing) |
| Play Integrity | Kotlin `com.google.android.play:integrity`, **standard requests** (`StandardIntegrityManager`), exposed over the MethodChannel |
| Token crypto | Ed25519. App verifies with the Dart `cryptography` package; server signs with Web Crypto in the Worker. |
| Secure storage | `flutter_secure_storage` (Owner PIN hash, install ID) |
| Fonts | **Plus Jakarta Sans bundled as assets** (SIL OFL). Do **not** use the `google_fonts` runtime fetch (it downloads over the network). |
| Icons | Lucide icon set (`lucide_icons_flutter` or bundled SVGs) |
| Localization | Flutter `gen_l10n` with ARB files: `app_en.arb`, `app_ur.arb` |
| Network | `INTERNET` permission **only** for the license-server token exchange (§12.6). One HTTP client, one host. |
| License server | Cloudflare Workers (TypeScript) + Workers KV + Cron Triggers, in `server/` in the same repo. Google Play Developer API + Play Integrity API via a Google Cloud service account. |

---

## 5. Architecture

```
┌──────────────── Android (Kotlin) ────────────────┐        ┌──────────────────── Flutter (Dart) ────────────────────┐
│ PaidCheckListenerService                          │        │ InboxIngestor ── drains inbox → ledger_payments         │
│  onNotificationPosted(sbn)                        │        │                                                         │
│   ├─ consent given? else return                   │        │ CheckFlow                                               │
│   ├─ package in allowlist? else return            │        │   share/gallery → OCR → ReceiptExtractor                │
│   ├─ SMS/messaging deny list? return              │        │   → (review form if needed) → Matcher → Verdict         │
│   ├─ read extras into locals only                 │        │                                                         │
│   ├─ NotificationParser (rules JSON)              │        │ Matcher (pure function)                                 │
│   └─ insert parsed fields → pc_inbox.db           │ Method │ Actions (DB transactions)                               │
│                                                   │◄──────►│                                                         │
│ InboxStore (pc_inbox.db)                          │ Event  │ PlanGate: canStartCheck(), canViewPayments()            │
│ ShareActivity (own task, route /share-check)      │Channel │ LicenseManager ── license_client.dart ──► License server│
│ IntegrityBridge (standard requests)               │        │                                                         │
│ DeviceKey (hashed ANDROID_ID)                     │        │ paidcheck.db (drift)   ·  DemoDb (in-memory, §10.5)     │
└───────────────────────────────────────────────────┘        └─────────────────────────────────────────────────────────┘
```

- **Two DBs, one writer each.** The listener runs when the Flutter engine isn't running. Kotlin writes only to `pc_inbox.db`; Dart owns `paidcheck.db`. Dart drains the inbox on app start, on resume and on `inboxUpdated` events, inserts into the ledger (deduplicated by `dedupe_key`), then acks the inbox rows (Kotlin deletes them). An item is acked only after the ledger insert commits.
- **Inbox holds parsed fields only**, never raw text. If parsing fails, nothing is inserted (only a masked counter, §12.3).
- **Licensing is isolated.** `LicenseManager` (`lib/billing/`) only exchanges tokens with the license server (§13). It must not import anything from `ledger/`, `check/`, `matcher/`, `demo/` or `core/db/`.

### 5.1 MethodChannel `com.paidcheck/bridge`
`ping`, `drainInbox`, `ackInbox(ids)`, `listenerStatus` → `{connected, lastConnectedAt, lastPaymentSeenAt}`, `openListenerSettings`, `openBatterySettings`, `isIgnoringBatteryOptimizations`, `installedAllowlistPackages`, `setConsent(bool)`, `setAllowlist(list)`, `deviceKey`, `prepareIntegrity`, `requestIntegrityToken(requestHash)`, `signingCertSha256`, `installerPackage`, `manufacturer`.
EventChannel `com.paidcheck/inbox_events`: emits `inboxUpdated`.
Share handoff: `ShareActivity` passes image bytes to Dart through `com.paidcheck/share` (`getSharedImage` → bytes + mime type, or an error code).

### 5.2 Project layout
```
lib/
  core/ (db/, models/, money.dart, names.dart, time.dart, trusted_clock.dart)
  ledger/ (inbox_ingestor.dart, ledger_repository.dart)
  check/ (ocr_service.dart, receipt_extractor.dart, receipt_rules.dart, check_flow.dart)
  matcher/ (matcher.dart, verdict.dart)            ← pure, fully unit tested
  actions/ (confirm_order.dart, link_payment.dart, mark_used.dart, reject.dart, check_again.dart, unlink.dart, resolve_conflict.dart, select_candidate.dart)
  billing/ (billing_service.dart, license_manager.dart, license_client.dart, plan_token.dart, plan_gate.dart)
  demo/ (demo_db.dart, demo_seed.dart)
  l10n/ (app_en.arb, app_ur.arb)
  ui/ (onboarding/, home/, check/, verdict/, history/, payments/, conflicts/, settings/, paywall/, demo/, theme/)
server/ (src/index.ts, src/google.ts, src/license.ts, src/free_quota.ts, src/rtdn.ts, src/crypto.ts, wrangler.toml, test/)
android/app/src/main/kotlin/com/paidcheck/app/
  listener/ (PaidCheckListenerService.kt, NotificationParser.kt, ParserRules.kt, DenyList.kt)
  inbox/ (InboxStore.kt)
  share/ (ShareActivity.kt)
  bridge/ (PaidCheckChannel.kt, IntegrityBridge.kt, DeviceKey.kt)
android/app/src/debug/…   ← debug-only simulator and debug allowlist (§16.3); absent from release
assets/rules/ (notification_rules.json, receipt_rules.json)
assets/fonts/ (PlusJakartaSans-*.ttf)
assets/demo/ (demo_ledger.json, receipts/*.png)   ← invented, brand-neutral samples (§10.5)
test/fixtures/ (notifications/, receipts/)         ← PLACEHOLDER until field test
docs/ (privacy_policy.md, data_safety.md, play_checklist.md, app_access.md, field_test.md, store_listing.md)
DECISIONS.md, TESTING.md
```

---

## 6. Data model

All timestamps are UTC epoch milliseconds, displayed in device local time. All money is **integer paisa** (Rs 1,500.00 → `150000`). Never use floating point for money.

### 6.1 `ledger_payments`
| Column | Type | Notes |
|---|---|---|
| id | int PK | |
| source_package | text | e.g. JazzCash's package ID (real IDs confirmed in field test) |
| network | text enum | `jazzcash`, `easypaisa`, `sadapay`, `nayapay`, `bank_<code>`, `unknown` |
| amount_paisa | int | required |
| transaction_id | text? | normalised (§6.7); null if the notification has none |
| sender_name | text? | normalised |
| sender_digits | text? | digits as shown (may be partial) |
| received_at | int | `StatusBarNotification.postTime` |
| ingested_at | int | |
| status | text enum | `unclaimed`, `claimed`, `fulfilled` (UI: Not linked / Linked / Confirmed) |
| claimed_by_check_id | int? FK | |
| fulfilled_at | int? | |
| dedupe_key | text UNIQUE | `package|tid` if TID present, else `package|amount|name|postTime` |

### 6.2 `screenshot_checks`
| Column | Type | Notes |
|---|---|---|
| id | int PK | |
| created_at | int | |
| parent_check_id | int? FK | set when this check was created by editing an earlier check (§8.4) |
| counted | bool | true if it used a free check (false for Pro or rechecks) |
| image_sha256 | text | hash of the shared image bytes; the image is **not** persisted |
| receipt_network | text? | |
| receipt_tid | text? | normalised |
| receipt_amount_paisa | int? | |
| receipt_payer_name | text? | normalised |
| receipt_payer_digits | text? | |
| receipt_time | int? | |
| fields_edited | bool | true if any OCR value was changed by the user |
| verdict | text enum | one of the 7 codes (§9.1) |
| verdict_reason | text? | e.g. `TID_USED`, `IMAGE_REUSED`, `PAYMENT_FULFILLED`, `TID_AMOUNT_MISMATCH` |
| hold_dispatch | bool | |
| matched_payment_id | int? FK | |
| candidate_payment_ids | text? | JSON array (verdict 3) |
| status | text enum | `open`, `claimed`, `fulfilled`, `frozen`, `rejected` (UI: Waiting / Linked / Confirmed / On hold / Rejected) |
| order_note | text? | optional free text |
| last_evaluated_at | int | |

### 6.3 `used_receipts`
| Column | Type | Notes |
|---|---|---|
| receipt_tid | text PK | normalised |
| check_id | int FK | |
| source | text enum | `fulfilled`, `logged_manually` |
| used_at | int | shown as "original order time" |

### 6.4 `conflicts`
| Column | Type | Notes |
|---|---|---|
| id | int PK | |
| payment_id | int FK | |
| check_a_id / check_b_id | int FK | existing claimant / new claimant |
| created_at, resolved_at | int, int? | |
| resolution | text? | `a_wins`, `b_wins`, `both_rejected` |

### 6.5 `settings` (key/value)
`ceiling_paisa` (500000), `match_window_minutes` (15), `lookback_days` (7), `enabled_packages` (JSON), `consent_given_at`, `ledger_start_at`, `onboarding_complete`, `language` (`en`/`ur`), `max_seen_time`, `share_tip_shown`.

### 6.6 `plan_tokens` and `free_usage`
- `plan_tokens`: `type` (`pro` | `free`) PK, `token` (signed string), `iat`, `exp`, `week` (free only). Verified on every read (§13.6).
- `free_usage`: (`install_id`, `week_start`) PK, `used` int. Incremented in the same transaction that creates a counted check.

### 6.7 Normalisation rules (`core/names.dart`, shared by ledger and receipt paths)
- **TID:** uppercase; strip spaces, hyphens and leading/trailing punctuation. No other transformation (no O→0).
- **Name:** trim, collapse internal whitespace, case-fold. **No fuzzy matching**, no removal of titles/initials. If either side contains masking (`*`, `•`, runs of `x`), the name is **unavailable** for composite matching.
- **Digits:** keep `0-9` only. Two digit strings match if the shorter (min length 4) is a suffix of the longer. Fewer than 4 digits on either side → digits unavailable.
- **Amount:** parse `Rs`, `Rs.`, `PKR`, commas, optional `.00`. Reject if more than one candidate amount is found in the field.

### 6.8 Retention
- `ledger_payments` and `screenshot_checks` older than **180 days** are deleted on app start.
- `used_receipts` are kept **365 days** (reuse protection outlives the ledger).
- Settings → Privacy & data → **Delete all PaidCheck data** (Owner PIN): deletes both DBs, settings except `install_id`, and plan tokens, then returns to onboarding. Free-check limits still apply (they are enforced per phone, §13).

---

## 7. Notification ledger

### 7.1 Listener service (Kotlin)
`PaidCheckListenerService : NotificationListenerService`, declared with `BIND_NOTIFICATION_LISTENER_SERVICE`. In `onNotificationPosted`, in this order:
1. Return if consent has not been given (`consent_given` mirrored to native SharedPreferences via `setConsent`). **Nothing is read before consent**, in any build.
2. Return if `sbn.packageName` is not in the enabled allowlist (mirrored via `setAllowlist`).
3. Return if the package is on the hard-coded deny list: the default SMS app (`Telephony.Sms.getDefaultSmsPackage`), `com.google.android.apps.messaging`, `com.samsung.android.messaging`, `com.whatsapp`, `com.whatsapp.w4b`, `org.telegram.messenger`, `com.facebook.orca`, `com.truecaller`. Cannot be overridden.
4. Read `EXTRA_TITLE`, `EXTRA_TEXT`, `EXTRA_BIG_TEXT`, `EXTRA_TEXT_LINES` into local variables only.
5. `NotificationParser.parse(package, title, text)`. Only **incoming credit** rules produce a result; outgoing payments, OTPs, promos and balance alerts are ignored.
6. Insert the result into `pc_inbox.db`; emit `inboxUpdated` if the Flutter engine is attached.
7. Locals go out of scope. Raw strings are never written anywhere.

Also: handle `onListenerDisconnected` → `requestRebind`; record `last_connected_at` and `last_payment_seen_at`. On `onListenerConnected`, process `getActiveNotifications()` through the same steps (catches payments posted while the app was killed); dedupe makes this safe. No `Log.*` with notification content; a test fails the build if `Log.`/`println` in `listener/` uses any value derived from extras.

### 7.2 Allowlist (confirm package IDs in field test)
JazzCash, Easypaisa, SadaPay, NayaPay, Meezan Bank, HBL. The wallet-apps screen shows only allowlist apps installed on the device, detected through a `<queries>` block listing those package names (§12.7).

### 7.3 Parser rules (`assets/rules/notification_rules.json`)
Rules are data. Kotlin loads them at service start.
```json
{
  "version": 1,
  "packages": {
    "<package.id>": {
      "network": "jazzcash",
      "rules": [
        {
          "id": "jc_incoming_v1",
          "status": "PLACEHOLDER",
          "must_contain_any": ["received"],
          "must_not_contain_any": ["sent", "OTP", "balance is"],
          "pattern": "(?i)received\\s+Rs\\.?\\s*(?<amount>[\\d,]+(?:\\.\\d{1,2})?)\\s+from\\s+(?<name>.+?)\\s*(?:\\((?<digits>[\\d*]+)\\))?.*?(?:TID|Trx ID)[:\\s]*(?<tid>[A-Z0-9]+)"
        }
      ]
    }
  }
}
```
- Named groups: `amount` (required); `tid`, `name`, `digits` (optional).
- First matching rule wins. A notification matching no rule is dropped (masked counter only).
- **Release gate:** the release build refuses to start the listener for any package whose rules are all `PLACEHOLDER`, and the wallet-apps screen hides that package. Real rules (status `VERIFIED`) come from the field test.
- Every rule needs ≥ 1 positive and ≥ 1 negative fixture (outgoing, OTP, promo, balance alert). Fixtures use fake names, amounts and TIDs.

### 7.4 Ingestion (Dart)
- `InboxIngestor.drain()` runs on app start, on `resumed` and on each `inboxUpdated`. Idempotent.
- Insert with `ON CONFLICT(dedupe_key) DO NOTHING`, then ack.
- After ingestion, re-evaluate checks with verdict `NO_PAYMENT_FOUND` or `MULTIPLE_CANDIDATES` that are still `open` and were created within (match window + 60 min). If a verdict changes, show a banner: "A waiting check now has a result."

---

## 8. Screenshot check

### 8.1 Intake (WhatsApp is the main path)
User flow: in WhatsApp (or WhatsApp Business) open the buyer's image → Share → **PaidCheck** → verdict → back in the same chat.
- **`ShareActivity`** (a `FlutterActivity` subclass) handles `ACTION_SEND` / `ACTION_SEND_MULTIPLE` with `image/*`. Manifest: `taskAffinity=""`, `excludeFromRecents="true"`, `launchMode="singleTask"`, initial route `/share-check`. Home also has "Pick from gallery".
- **Read bytes immediately** from the `content://` URI (WhatsApp's read grant is temporary). Never request storage permissions.
- **Return to WhatsApp:** any verdict action, "Done" or Back calls `finish()`, which returns to the WhatsApp chat. Never open Home in the share task.
- **Top of share sheet:** publish one static Sharing Shortcut ("Check with PaidCheck") via `ShortcutManagerCompat` + `<share-target>` for `image/*`. The system controls ranking, so show a one-time tip after onboarding: "In the share menu, long-press PaidCheck and tap Pin."
- **Multiple images:** process the first, show "1 of 3 — share them one at a time".
- **Compressed images:** OCR must work on WhatsApp-compressed ~1280 px JPEGs (include such fixtures). Images sent as documents work the same.
- **Not an image:** "Send a screenshot or photo of the receipt" and close.
- Compute `image_sha256` from the bytes. Don't copy or persist the image after OCR.
- Before OCR, call `PlanGate.canStartCheck()` (§13.6). If blocked, show the paywall or the "free checks used" message; never run OCR first.

### 8.2 OCR
ML Kit Text Recognition (Latin), on-device, bundled model. Target ≤ 1.5 s on a mid-range phone. Pass recognised blocks (in line order) to `ReceiptExtractor`; discard the full OCR text after extraction.

### 8.3 Receipt extraction (`assets/rules/receipt_rules.json`)
- Per network: detection keywords, label patterns for TID ("Transaction ID", "TID", "Trx ID", "Reference No"), amount, payer name ("From", "Sender"), payer digits, date/time formats.
- Output `ReceiptFields { network?, tid?, amountPaisa?, payerName?, payerDigits?, receiptTime?, confidence per field }`. Every field is nullable; never guess.
- More than one TID-like value → TID null, message "Couldn't read the transaction ID clearly".

### 8.4 Review, editing and Check again
- **Fast path (default):** if amount **and** (TID or payer name) were read with high confidence (one unambiguous value per field), go straight to the verdict. The verdict lists the fields it used and has an "Edit details" link.
- **Review form:** shown only when a needed field is missing or ambiguous. Amount and TID are the most prominent fields. Order note is optional.
- **Counting:** running the matcher on new details = one check = one free check (§13), unless the user has Pro.
- **Check again** re-runs the matcher on the check's **saved, unchanged** details. Free; never counts.
- **Edit after a verdict** creates a **new check** (`parent_check_id` = old check) that counts; the old check stays in history unchanged. On free plans the link reads "Editing starts a new check (3 left this week)".
- Any edit sets `fields_edited = true`, shown as an "Edited" chip on the verdict and in history. Editing never bypasses matching.

---

## 9. Matching engine

### 9.1 Verdicts
Codes are internal. Screens use the **UI title** and **UI actions** exactly (English; Urdu in `app_ur.arb`).

| # | Code | Colour token | UI title | Meaning | UI actions (primary / secondary) |
|---|---|---|---|---|---|
| 1 | `VERIFIED_MATCH` | `verdict/verified` | **Payment received** | Same-network TID + amount found, unclaimed | **Confirm order** / Not now |
| 2 | `LIKELY_MATCH` | `verdict/likely` | **Bank transfer matched** | Exactly one unclaimed payment matches the composite rule | **Link payment to this order** / Not now. If `hold_dispatch`: subtitle "Large amount — confirm it in your bank app before delivering", actions **Link payment & hold order** / Owner: confirm in bank app |
| 3 | `MULTIPLE_CANDIDATES` | `verdict/multiple` | **2 payments look the same** | 2+ unclaimed payments fit | **Check again** / Owner: pick the payment |
| 4 | `RECEIPT_ALREADY_FULFILLED` | `verdict/used` | **Screenshot already used** | Receipt TID or image already used | **Reject screenshot** / View original order |
| 5 | `CONFLICT_ALREADY_CLAIMED` | `verdict/conflict` | **Two orders, one payment** | Payment is linked to another open order | **Owner: choose an order** / Back to home |
| 6 | `PREDATES_LEDGER` | `verdict/predates` | **Sent before setup** | Receipt older than setup / outside lookback | **I checked — mark as used** / Not now |
| 7 | `NO_PAYMENT_FOUND` | `verdict/none` | **No payment found yet** (or **Amount doesn't match** when `reason = TID_AMOUNT_MISMATCH`) | No matching notification | **Check again** / Reject screenshot (for mismatch: **Reject screenshot** / Back to home) |

Subtitles (exact):
1. "This exact payment arrived on this phone. Go ahead with the order."
2. "Matched by amount and the sender's full name. Link it to this order."
3. "Both are Rs {amount} from the same name. Check your bank app to pick the right one."
4. "This payment was already used for another order. Ask the buyer for a new payment."
5. "This payment is already linked to another order. Both are on hold until the owner decides."
6. "This payment is from before PaidCheck was set up, so it can't be checked here. Look in your bank app."
7. "Nothing matching has arrived on this phone yet. Wait before delivering." / mismatch: "The payment is real, but the screenshot shows a different amount. Do not deliver."

Footer on every verdict: "Based on payment notifications on this phone. If in doubt, confirm in your bank app."
Tone: never accuse the buyer; never use the word "fake" on a verdict.

### 9.2 Inputs
```dart
Verdict match({
  required ReceiptFields receipt,
  required String imageSha256,
  required List<LedgerPayment> ledger,
  required Map<String, UsedReceipt> usedReceipts,
  required List<CheckSummary> priorChecks,   // image hash + claimant lookup
  required int ledgerStartAt,
  required int now,                          // trusted now (§13.6), passed in
  required MatcherSettings settings,         // window, lookback, ceiling
});
```
Pure: no DB, no clock reads, no randomness, no I/O.

### 9.3 Algorithm (strict order; first rule that fires wins)
**Step A — Reuse**
1. `receipt.tid != null` and in `usedReceipts` → **4** (`TID_USED`, include `used_at`).
2. A prior check with the same `image_sha256` has status `fulfilled` → **4** (`IMAGE_REUSED`).

**Step B — Same-network TID** (only if `receipt.tid != null`)
3. Find payments with `transaction_id == receipt.tid` (and the same `network` when both are known).
4. If found:
   - status `fulfilled` → **4** (`PAYMENT_FULFILLED`)
   - status `claimed` by a different check → **5**
   - `amount_paisa != receipt.amountPaisa` or receipt amount null → **7** (`TID_AMOUNT_MISMATCH`). **Never green.**
   - otherwise → **1**

**Step C — Composite** (cross-network, or TID not found)
5. Requires `receipt.amountPaisa` **and** an unmasked `receipt.payerName`; otherwise go to Step D.
6. Window: `[receiptTime − window, receiptTime + window]` if `receiptTime` present, else `[now − window, now]`.
7. Candidate = equal amount **and** equal normalised name **and** `received_at` in window **and** (if both sides have digits, they match).
8. Partition:
   - exactly 1 `unclaimed` → **2** (`hold_dispatch = amount > ceiling`)
   - 2+ `unclaimed` → **3** (candidate IDs)
   - 0 `unclaimed`, ≥ 1 `claimed` → **5**
   - 0 `unclaimed`, all `fulfilled` → **4** (`PAYMENT_FULFILLED`)
   - none → Step D

**Step D — No match**
9. `receiptTime != null` and (`receiptTime < ledgerStartAt` or `receiptTime < now − lookback`) → **6**.
10. Otherwise → **7**.

**Invariants (property-tested):** no path returns 1 without a non-null receipt TID equal to a ledger TID with equal amount; no path returns 1 or 2 for a payment that isn't `unclaimed`; same inputs → same verdict.

### 9.4 Actions
Each runs in one DB transaction and **re-runs the matcher first**; if the verdict changed, abort and show the new verdict.

| Internal action | UI label | Allowed from | Effect |
|---|---|---|---|
| ConfirmOrder (Mark Fulfilled) | Confirm order | 1; or a `claimed` check | payment → `fulfilled`; check → `fulfilled`; TID → `used_receipts(fulfilled)`. If `hold_dispatch`: dialog "I confirmed this payment in my bank app" + Owner PIN. |
| LinkPayment (Claim & Lock) | Link payment to this order | 2 | payment → `claimed` (`claimed_by_check_id`); check → `claimed`. TID goes to `used_receipts` only on ConfirmOrder. |
| SelectCandidate | Owner: pick the payment | 3 | Owner PIN + "I verified this payment in my bank app" → LinkPayment on the chosen payment. |
| Freeze (automatic) | — | 5 | create `conflicts` row; both checks → `frozen`; payment stays `claimed`. |
| ResolveConflict | Give payment to Order A/B · Neither — release the payment | Conflict screen | Owner PIN. Winner keeps/gets the link, loser → `rejected`; "Neither": payment → `unclaimed`, both → `rejected`. |
| MarkUsed (Log TID) | I checked — mark as used | 6 | Owner PIN. TID → `used_receipts(logged_manually)`; check → `fulfilled`. Disabled if TID is null ("No transaction ID to mark"). |
| Reject | Reject screenshot | 4, 7 | check → `rejected`. |
| CheckAgain (Recheck) | Check again | 3, 7 | drain inbox; re-run the matcher on **saved, unchanged** fields; update verdict. Never counts. |
| Unlink (Release claim) | Unlink payment (order cancelled) | `claimed` check | Owner PIN. payment → `unclaimed`; check → `open`. |

Scanning never locks anything. Only LinkPayment and ConfirmOrder change payment state.

---

## 10. Screens, copy and design

### 10.1 Copy and language rules
Users confirm orders and deliver. They don't "ship" or "fulfil". Use everyday words; no logistics or accounting jargon.

| Internal term | On screen |
|---|---|
| Mark Fulfilled / fulfilled | Confirm order / Confirmed |
| Claim & Lock / claimed | Link payment to this order / Linked |
| unclaimed | Not linked |
| frozen | On hold |
| open (check) | Waiting |
| Log TID / logged | I checked — mark as used / Marked used |
| Recheck | Check again |
| Release claim | Unlink payment |
| ledger | Payments |
| ledgerStartAt / predates ledger | "PaidCheck set up" / Sent before setup |
| hold dispatch | "check your bank app before delivering" |
| receipt (buyer's) | screenshot |
| fake | never on verdicts; stats say "Problems caught" |

- Short sentences, one idea each. Every verdict says what happened **and** what to do next.
- Money first: the amount is the largest text on a verdict.
- **Urdu:** Settings → Language (English / اردو). In v1, Urdu covers the 7 verdict screens (titles, subtitles, buttons, footer), the paywall and the "free checks used" message; other screens stay English. Translations must be reviewed by a native speaker before release; if they aren't ready, ship English only and add Urdu in the first update. Urdu layouts are right-to-left; test them.
- Privacy promise (exact, everywhere it appears): **"Your payment data never leaves your phone. Only your plan (Pro or free checks) is checked online."**
- Marketing may use Roman Urdu ("Jaali screenshot? 2 second mein pakrein."). The app never mixes scripts on one screen.

### 10.2 Screen behaviour
1. **Onboarding** (linear, one time): Splash → Welcome (with "Explore with sample data" link to demo mode) → How it works → Who built it (real name, demo video, open-source filter, LinkedIn; links in config) → **Prominent disclosure + consent** → Notification access → Wallet apps → Keep PaidCheck running (battery) → Business-phone setup → Create owner PIN → You're all set.
   - **Disclosure:** says what is read (incoming payment notifications from apps you choose), what is kept (amount, transaction ID, sender name, time), what is never kept (balances, full notification text, SMS/OTPs, screenshot images), and the privacy promise (§10.1). Primary button "I understand & agree" sets `consent_given_at` and calls `setConsent(true)`. Back/Home/leaving the screen is not consent. Notification-access settings open **only after** this tap. Re-viewable from Settings → Privacy & data.
   - **Notification access:** deep-link to `ACTION_NOTIFICATION_LISTENER_SETTINGS`; poll status on resume.
   - **Wallet apps:** installed allowlist apps (via `<queries>`), all pre-selected; apps whose rules are still `PLACEHOLDER` are hidden in release builds.
   - **Battery:** open `ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS` (user exempts PaidCheck manually). Never declare `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`. OEM-specific steps for Xiaomi, Oppo, Vivo, Infinix, Tecno, Samsung (autostart, "no restrictions", lock in recents), chosen by `Build.MANUFACTURER`.
   - **Owner PIN:** 4–6 digits, salted hash. The screen warns: "If you forget it, you'll need to delete PaidCheck data to set a new one. Payment history will be cleared."
   - **All set:** records `ledger_start_at`; explains that earlier payments show as "Sent before setup".
2. **Home:** header (shop name, notification bell); listener health pill ("Listening · last payment 3 min ago" / red "PaidCheck isn't listening" card with "Turn access back on"); **Check a payment** card ("Share the screenshot from WhatsApp", button "Pick from gallery"); today stats (Confirmed today, Received, Need action); Needs attention list (on-hold conflicts, waiting checks); free plan line ("3 of 5 free checks left this week · Upgrade"); "Connect to the internet once to renew Pro" banner when needed.
3. **Reading screenshot:** progress steps ("Read text on this phone", "Found transaction ID and amount", "Matching against your payments"); "Nothing leaves this phone".
4. **Check details (review form):** only when needed (§8.4).
5. **Verdict:** coloured hero (icon, title, subtitle), payment card (amount large; sender, time, wallet, TID — never balance), actions per §9.4, "Edited" chip, footer disclaimer. `FLAG_SECURE`. No share/export.
6. **Order confirmed:** confirmation after ConfirmOrder ("This screenshot can't be used again"); "Check next screenshot" / "Back to home".
7. **Owner PIN sheet:** bottom sheet with keypad for owner actions; 5 wrong tries → 60 s lockout.
8. **History:** checks with verdict icon, name, amount, time, status chip; filters All / Needs action / Confirmed / Rejected; empty state. Detail screen shows verdict, details and activity timeline.
9. **Payments (Pro):** today's total + list (initials, name, wallet, time, amount, status chip); filters All / Not linked / Linked / Confirmed; footnote "Only amount, ID, sender and time are kept". **Free plan:** today's total and count, plus a locked card "See every payment with Pro"; rows are **not rendered**. `FLAG_SECURE`.
10. **Resolve conflict:** payment card; "Which order gets this payment?" options (Order A, Order B, Neither — release the payment); "The other order will be rejected. This can't be undone."
11. **Settings:** profile card (plan chip); Matching (Value limit, Match window, Too old to check after); Listening (Wallet apps, Notification access, Battery setup); App (Owner PIN, Language, Privacy & data, Subscription, Try demo, Privacy policy, About). Changing Matching, Wallet apps or PIN needs the Owner PIN.
12. **Paywall:** "PaidCheck Pro"; "One fake order costs more than a month of Pro."; features (Unlimited screenshot checks · See every payment · Every order checked for reused or edited screenshots · Staff-safe — no wallet access needed); price card "Monthly · Rs 1,000 · About Rs 33 a day"; subscription terms line "Renews automatically every month until cancelled. Cancel anytime in Google Play."; "Upgrade with Google Play"; "Restore purchase"; "Free checks reset every Monday".
13. **Subscription (Pro):** plan card (renewal date, price), this-month stats (Checks, Problems caught, Reused stopped), "Manage in Google Play", "Restore purchase".
14. **Privacy & data:** "Kept on this phone" / "Never kept" lists; the privacy promise; "Delete all PaidCheck data" (Owner PIN, §6.8).

### 10.3 Figma screen map
Figma file "PaidCheck — App UI v1", page "Screens": O1–O11 (onboarding), H1–H6 (home & check), V1, V2, V2b, V3, V4, V5, V6, V7, V7b, Order Confirmed, Owner PIN sheet (verdicts), L1–L5 (history, check detail, payments, resolve conflict, empty), S1–S6 (settings, matching rules, wallet apps, paywall, subscription, privacy & data). Components page: Status Bar, Button (Primary/Secondary/Danger/Ghost), Bottom Nav (Home/History/Payments/Settings). If Figma text differs from §9–§10, **this document wins**. Screens not yet in Figma (demo picker, demo banner, language setting, "free checks used" sheet) follow the same components and tokens.

### 10.4 Design tokens (mirror of the Figma variables)
| Token | Hex | Use |
|---|---|---|
| `ink/900` | #0E1525 | primary buttons, headings, dark cards |
| `ink/700` | #1F2A3D | dark surfaces |
| `bg/canvas` | #F7F5F1 | app background |
| `bg/surface` | #FFFFFF | cards |
| `bg/subtle` | #EFECE6 | chips, notes, keypad keys |
| `border/default` | #E7E2D9 | card borders, dividers |
| `text/primary` | #0E1525 | |
| `text/secondary` | #5A6170 | |
| `text/tertiary` | #9097A3 | |
| `text/on-dark` | #FFFFFF | |
| `accent/gold` / `accent/gold-tint` | #C9A24D / #F6EEDB | **Pro only** |
| `verdict/verified` / tint | #0B7A57 / #E4F2EC | verdict 1 |
| `verdict/likely` / tint | #2350C4 / #E7EDFA | verdict 2 |
| `verdict/multiple` / tint | #A8670F / #F8EEDD | verdict 3 |
| `verdict/used` / tint | #9C2A62 / #F6E7EF | verdict 4 |
| `verdict/conflict` / tint | #5B3CC4 / #EEEAFB | verdict 5 |
| `verdict/predates` / tint | #5F6878 / #EDEEF1 | verdict 6 |
| `verdict/none` / tint | #B42A2A / #F8E7E5 | verdict 7 |

**Type (Plus Jakarta Sans):** Display ExtraBold 28/34 (−0.6) · Amount ExtraBold 32/38 (−1) · H1 Bold 22/28 (−0.4) · H2 Bold 18/24 (−0.2) · Title SemiBold 16/22 · Body Regular 15/22 · Body Medium 15/22 · Small Regular 13/18 · Small Medium 13/18 · Caption Medium 12/16 · Overline Bold 11/14 (+0.8, uppercase) · Button Bold 15/20.
**Shape:** cards radius 16, buttons radius 16 / height 54, chips fully rounded, screen padding 16. Cards: 1 px `border/default` + soft shadow (y 4, blur 16, 5% ink). Verdict heroes: solid verdict colour + a top-to-bottom white sheen (16% → 0%).
**Rules:** strong colours only on verdicts; gold only on Pro; meaning is always icon + title, never colour alone; touch targets ≥ 48 dp; edge-to-edge with correct insets (Android 16).

### 10.5 Demo mode (required for launch)
Purpose: Play reviewers, store screenshots, TikTok demo, and sellers who want to try before granting access.
- **Entry:** "Explore with sample data" on Welcome (before any permission) and Settings → Try demo.
- **Data:** a separate in-memory `DemoDb` seeded from `assets/demo/demo_ledger.json`. Never reads or writes `paidcheck.db`, never touches the listener, never calls the license server, never counts free checks.
- **Content:** a "Try a sample screenshot" grid of bundled images in `assets/demo/receipts/`, one per outcome (verdicts 1–7 and amount mismatch). Each runs through the **real** OCR, extractor and matcher against the demo ledger. A "Simulate incoming payment" button adds a sample payment to the demo ledger, so reviewers can see a "No payment found yet" check turn into "Payment received".
- **Samples are invented:** a generic "Wallet app" receipt style with made-up names, amounts and TIDs. No real wallet/bank logos, colours or layouts.
- **Visible at all times:** a top banner "DEMO · sample data · Exit demo". Exiting returns to where the user started.
- `FLAG_SECURE` is **off in demo mode only**, so the demo can be screen-recorded for marketing. Real verdict and Payments screens keep it on.
- Tests: each bundled sample produces its expected verdict on device; the demo never creates rows in `paidcheck.db`.

### 10.6 Implementing the Figma design
- **References in the repo:** `design/screens/<frame name>.png` (every frame in §10.3, exported from Figma at 2×) and `design/components.png` (the Components page). These images + §10.4 tokens + §9–§10 copy are the full UI spec. Text in the PNGs may be outdated; copy in this document wins.
- **UI kit first (`lib/ui/kit/`)**, before any screen: `AppTheme` (tokens §10.4 as a `ThemeExtension`, text styles), `AppButton` (primary/secondary/danger/ghost), `AppCard`, `StatusChip`, `NoteBanner`, `KvRow`, `AppBarRow`, `BottomNav` (Home/History/Payments/Settings), `ListRow` (icon or initials lead, title, sub, right value/chip), `AppField` (normal/error), `AppToggle`, `AppCheckbox`, `Segmented`, `PinKeypad`, `VerdictHero` (colour, icon, title, subtitle, sheen), `PaymentCard`, `DemoBanner`. Screens use only kit widgets and tokens — no hard-coded colours, sizes or fonts in screen code.
- **Kit gallery:** a debug-only screen showing every kit widget in every state, to compare side by side with `design/components.png`.
- **Screen sizes:** Figma frames are 360×800 dp. Screens must also work at 320–480 dp widths and with font scale 1.3: content scrolls instead of clipping, primary actions stay reachable, edge-to-edge insets are respected.
- **Fidelity check per screen:** run on the emulator at 360×800, take a screenshot, and compare with the PNG (layout, order, spacing, sizes, colours). Report differences you couldn't match.
- **Golden tests:** once a screen is approved, add a golden test (`matchesGoldenFile`) at 360×800 in English, plus Urdu for verdict screens, so later changes can't silently break the design.

---

## 11. Settings and defaults

| Setting (UI name) | Key | Default | Range | Owner PIN |
|---|---|---|---|---|
| Value limit | `ceiling_paisa` | Rs 5,000 | Rs 0–1,000,000 | Yes |
| Match window | `match_window_minutes` | 15 min | 10 / 15 / 20 / 30 min | Yes |
| Too old to check after | `lookback_days` | 7 days | 3 / 7 / 14 / 30 days | Yes |
| Wallet apps | `enabled_packages` | all installed allowlist | — | Yes |
| Owner PIN | (secure storage) | set at onboarding | 4–6 digits | Yes (old PIN) |
| Language | `language` | device language if Urdu, else English | English / اردو | No |

---

## 12. Privacy, security and compliance (hard requirements)

1. **Data minimisation:** only amount, transaction ID, sender name, sender digits and post time are extracted from notifications. Raw notification text (including balances) is never stored, logged, sent or displayed.
2. **Screenshots:** image bytes are never persisted; only extracted fields and a SHA-256 hash.
3. **Logging:** parse failures record only the package name + a format mask (e.g. `Aaaa Aa 9,999`). No `print`/`debugPrint`/`Log.*` with content. No crash or analytics SDKs (use Play Console vitals for crashes/ANRs).
4. **SMS:** no `READ_SMS`/`RECEIVE_SMS`; SMS and messaging apps are hard-denied in the listener (§7.1).
5. **Consent first:** the listener does nothing until `consent_given` is set (§7.1, §10.2).
6. **Network:**
   - `INTERNET` is used **only** by `lib/billing/license_client.dart`, which talks to one hard-coded HTTPS host per build type: the **dev** license server for debug builds, the **prod** license server for release builds (§13.7). A test fails the build if any other file imports `package:http`, `dio`, `dart:io` `HttpClient`, `Socket`, or contains a URL other than the license host and the config links (privacy policy, demo video, LinkedIn, GitHub) which are opened in the browser via `url_launcher`, never fetched.
   - Allowed request fields only: `packageName`, `productId`, `purchaseToken`, `installId`, `deviceKey`, `integrityToken`. **Never** amounts, names, TIDs, ledger rows, checks, screenshots or anything from a notification.
   - `network_security_config.xml`: cleartext disabled.
   - ML Kit bundled model; fonts bundled (no runtime downloads).
7. **Package visibility:** `<queries>` with only the allowlist package names. Never `QUERY_ALL_PACKAGES`.
8. **Anti-fraud surface:** `FLAG_SECURE` on Verdict and Payments screens (off only in demo mode). No export/share of verdicts.
9. **Backups:** `android:allowBackup="false"`; exclude DBs and secure storage from cloud backup and device-to-device transfer (`dataExtractionRules`).
10. **Owner PIN:** salted hash in `flutter_secure_storage`; 5 wrong attempts → 60 s lockout.
11. **No advertising ID:** the merged manifest must not contain `com.google.android.gms.permission.AD_ID` (add `tools:node="remove"` if a dependency adds it). Play Console advertising-ID declaration: "No".
12. **Data safety form:** data processed only on the phone is not "collected" under Play's definition and is not declared. Declare only what reaches the license server: **Financial info → Purchase history** (Play purchase token) and **Device or other IDs** (random install ID, hashed Android ID). Collected, not shared, encrypted in transit, purposes "App functionality" and "Fraud prevention, security, and compliance", required. Draft in `docs/data_safety.md`.
13. **Privacy policy:** plain-language `docs/privacy_policy.md`, published at a public URL (GitHub Pages), linked in Play Console and in Settings. Must match the disclosure screen and Data safety form.
14. **License server data:** only what §13.7 lists. Raw purchase tokens and raw Android IDs are never stored. No request-body logging.

### 12.1 Google Play policy checklist (all rows must pass before production)
| Area | Requirement |
|---|---|
| Target API | `targetSdk 36` (§4). |
| Notification access | Prominent in-app disclosure + affirmative consent **before** opening notification-access settings; nothing read before consent (§10.2, §12.5). |
| Sideloading | Testers install via Play testing tracks only; never send APKs over WhatsApp. |
| SMS | Not used. |
| Package visibility | `<queries>` only; no `QUERY_ALL_PACKAGES`. |
| Battery | Settings intent only; no `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`. |
| Accessibility | AccessibilityService never used. |
| Billing | Pro sold only through Google Play Billing; no other payment links or text. |
| Subscription disclosure | Paywall shows price, period, auto-renewal and how to cancel (§10.2). |
| Financial features declaration | Completed. PaidCheck moves no money, holds no funds and gives no loans or advice; choose the accurate option after reading Google's definitions (most likely "My app doesn't provide any financial features"); record the reasoning in `DECISIONS.md`. |
| Data safety | Per §12.12; matches the privacy policy and real traffic (§16.4 proxy check). |
| Advertising ID | Declared "No"; no AD_ID permission (§12.11). |
| Ads | Declared "No ads". |
| App access | Reviewer instructions provided (§19.4). |
| Trademarks | Wallet/bank names only to describe compatibility ("Works with JazzCash, Easypaisa…"). No wallet/bank logos, colours or layouts in the icon, screenshots, demo samples or UI; no wallet names in the title or icon. Listing says "PaidCheck is independent and not affiliated with JazzCash, Easypaisa or any bank." |
| Claims | Never promise 100% fraud prevention; keep the verdict footer. Store screenshots and video show the real app (demo mode). |
| Target audience / rating | 18+; content-rating questionnaire completed. |
| Android ID | Hashed, used only for fraud prevention (free checks, trials); never for ads/analytics or linked to the advertising ID. |

---

## 13. Monetisation and licensing

### 13.1 Plans
- **Free:** 5 checks per week **per phone** (not per install), from a signed weekly free-check token (§13.5). Uninstalling, reinstalling or clearing data does not give new free checks.
- **Always free:** Check again (same details), history, conflict resolution, today's payment total and count, demo mode.
- **Pro (Rs 1,000/month):** unlimited checks and the full Payments list. Play product ID `paidcheck_pro`, base plan `monthly`, auto-renewing, price PKR 1,000.
- Pro is unlocked **only** by a valid signed license from the license server, never by the local Play purchase state alone. Handle pending purchases (no Pro until `PURCHASED`), grace period, account hold and restore.
- When the free limit is hit, existing checks can still be finished; only new checks are blocked.
- Keep the price **under Rs 2,000/month**: many Pakistani users pay on Play through mobile carrier billing, which has a monthly cap. Test purchases with carrier billing too.
- **Free trial:** off at launch. If added later: a Play subscription offer, plus the per-phone trial record (§13.5).

### 13.2 Principle
Checking payments is 100% offline. What a phone may do is decided by **signed tokens** from the license server: a **Pro license** (after the server asks Google directly whether the subscription is real) and a **weekly free-check token** (tied to the phone). Tokens work offline until they expire and renew silently when online. Only the server holds the signing key, so a patched app or fake Play response can't create a valid token.

### 13.3 Identifiers
- **Install ID:** random 128-bit value generated on first launch, stored in `flutter_secure_storage`; changes when app data is cleared.
- **Device key:** `hex(sha256("paidcheck-device-v1:" + Settings.Secure.ANDROID_ID))`, computed on the phone. `ANDROID_ID` is scoped to the signing key, user and device, survives reinstall and changes only on factory reset; Play App Signing keeps the key stable. The server stores only `HMAC(serverSecret, deviceKey)`.
- Neither ID is used for ads, analytics or tracking.

### 13.4 Pro license — `POST /v1/license`
**Request:** `{packageName, productId, purchaseToken, installId, deviceKey, integrityToken}` with Play Integrity standard request `requestHash = hex(sha256(deviceKey + "|" + installId + "|" + purchaseToken))`.
**Server checks:**
1. Integrity: decode via Play Integrity API; `requestHash` must match; `appRecognitionVerdict == PLAY_RECOGNIZED`, else `{status:"app_not_recognized"}`. `deviceIntegrity` is recorded, not enforced.
2. Subscription: Play Developer API `purchases.subscriptionsv2.get`. `packageName == com.paidcheck.app`; product `paidcheck_pro`; `subscriptionState` ∈ {`ACTIVE`, `IN_GRACE_PERIOD`} or (`CANCELED` and expiry in the future); not marked revoked in KV. Otherwise `{status:"not_pro"}`. If the response has `linkedPurchaseToken`, carry over that token's install list and revoked flag.
3. Acknowledge the purchase server-side if not yet acknowledged.
4. Install binding: `HMAC(purchaseToken)` → `installIds[]`, max **2** active installs; a 3rd replaces the least recently verified one.
**Response:** `{status:"ok", token:"<base64url(payload)>.<base64url(signature)>"}` with payload
`{"v":1,"kid":"k1","type":"pro","pkg":"com.paidcheck.app","product":"paidcheck_pro","install":"<installId>","iat":<ms>,"exp":<ms>,"subExp":<ms>}`.
**Lifetime:** within 7 days of the subscription `startTime`: `exp = now + 7 days`; afterwards `exp = min(now + 30 days, subscriptionExpiry + 3 days)`.
**Refunds/revocations:** `POST /v1/rtdn` (Pub/Sub push; verify the push auth JWT) marks the purchase revoked on `SUBSCRIPTION_REVOKED` or voided/refunded events **[FAST-FOLLOW]**. A daily cron checks the Voided Purchases API as a backup **[FAST-FOLLOW]**. Until these ship, the 7-day first-week license limits exposure.

### 13.5 Weekly free-check token — `POST /v1/free-quota`
**Request:** `{packageName, installId, deviceKey, integrityToken}` with `requestHash = hex(sha256(deviceKey + "|" + installId))`.
- **Week:** Monday 00:00 to Monday 00:00 Pakistan time (UTC+5), from the **server clock**.
- Same integrity rule as §13.4.
- **Record per device-week:** `HMAC(deviceKey)|weekStart` → `{installId, granted}`.
  - First request this week → `granted = 5`, store the install ID.
  - Same install again → same token.
  - Different install, same device, same week → `granted = 0`. App message: "Your 5 free checks for this week were already used on this phone. They come back Monday, or go Pro."
- **Payload:** `{"v":1,"kid":"k1","type":"free","pkg":"com.paidcheck.app","install":"<installId>","week":<weekStart>,"granted":5,"iat":<ms>,"exp":<weekEnd>}`.
- Rate limit: 30 requests/hour per device key.
- **Trial record (only if a trial is offered):** `HMAC(deviceKey)` → `trialUsedAt`; a second trial on the same phone → `not_pro` with reason `trial_already_used`. Play Integrity device recall can later add a bit that survives factory reset **[FAST-FOLLOW]**.

### 13.6 App rules (`lib/billing/`)
- **Verification** (offline, on every launch and before every gated action): Ed25519 signature valid for the `kid` (public keys stored split, assembled at runtime); `pkg` matches; `install` == this install ID; `type` fits the action; `exp > trustedNow`. Any failure → no token; no crash, no error dialog.
- **Trusted clock:** `max_seen_time` = latest of device clock, ledger `received_at`, check times and token `iat`s. `trustedNow = max(deviceClock, max_seen_time)`. Moving the clock back never extends a token or reopens a week.
- **Gates (`plan_gate.dart`):** `canStartCheck()` = valid Pro license, or valid free token for the current week with `used < granted`. `canViewPayments()` = valid Pro license. Called from every entry point (share intake, gallery, review form, Check button, Payments screen), not one easily patched `if`. R8 obfuscation on.
- **Refresh:** when online, on start/resume: Pro license if older than 24 h; free token if missing or from an older week; Integrity `prepareIntegrity` (warm-up) once per process start. Failures are silent, retried with backoff; existing tokens keep working until `exp`.
- **No free token this week and offline:** "Connect to the internet to get this week's free checks."
- **Pro expired and offline:** Pro features pause, free token applies if valid, Home banner "Connect to the internet once to renew Pro."
- **Local Play signature check** (`originalJson` + signature with the Play Console public key) runs first as a cheap filter; it never unlocks Pro by itself.
- **Self checks (release builds only):** if `signingCertSha256` ≠ the Play App Signing cert or the installer isn't Google Play, don't request tokens (the server would refuse anyway); free and Pro gates stay closed; demo mode still works. Debug builds skip these checks and talk to the dev server (§13.7).

### 13.7 Server (`server/`, Cloudflare Worker)
- Endpoints: `POST /v1/license`, `POST /v1/free-quota`, `POST /v1/rtdn` **[FAST-FOLLOW]**; cron trigger for voided purchases **[FAST-FOLLOW]**. HTTPS JSON only. Errors return `{status:"<code>"}` with HTTP 200 for expected outcomes (`not_pro`, `app_not_recognized`, `rate_limited`) and 5xx only for server faults.
- **Secrets** (`wrangler secret put`): Ed25519 private key(s) with `kid`, HMAC secret, Google service-account JSON. Never in the repo. Key rotation: add a new `kid`, ship an app update that knows it, then switch signing.
- **Storage (KV):** only HMACs, install IDs, timestamps, counts, product and subscription expiry; device-week records expire after 8 weeks. Raw purchase tokens are used for the Google call and never stored.
- **Logging:** status codes and counts only. Never request bodies, purchase tokens, install IDs or device keys.
- **Google setup:** Cloud project with Play Developer API and Play Integrity API; service account linked in Play Console with financial-data and order permissions; Play Integrity linked to the Cloud project (project number used for standard requests). RTDN Pub/Sub topic **[FAST-FOLLOW]**.
- **Two deployments:** `paidcheck-license-dev` and `paidcheck-license-prod`, with **different** signing keys (`kid` `dev1` vs `k1`). Only the dev Worker accepts debug builds: it treats `appRecognitionVerdict` `UNRECOGNIZED_VERSION` as allowed and skips the Play subscription call when the purchase token starts with `dev-test-`. Release builds embed only the prod public key, so dev tokens never work in release. The prod Worker never has these exceptions (a test asserts it).
- Free tiers of Cloudflare and Google Cloud cover this scale. If the server is down, existing tokens keep working until they expire.

### 13.8 Threats covered
| Threat | Result |
|---|---|
| Reinstall / Clear data for 5 new free checks | Blocked: per-phone weekly record; new install that week gets 0. |
| Edit details + Check again to check many screenshots free | Blocked: edits create new counted checks (§8.4). |
| Using the Payments list instead of checks | Payments rows are Pro-only. |
| Fake "purchase successful" responses | Blocked: our server asks Google. |
| Forged/edited token | Blocked: signature fails. |
| Copying a token to another phone | Blocked: install ID mismatch. |
| Sharing one subscription widely | Limited to 2 active installs. |
| Clock tricks | Blocked: server-defined weeks; trusted clock. |
| Buy, refund, keep using offline | Limited: 7-day first-week licenses; RTDN revocation (fast-follow). |
| Blocking the license server | Works only until the current token expires. |
| Second free trial on a new Google account | Blocked by per-phone trial record (if trials are enabled). |
| Factory reset | Accepted (wipes the phone); device recall later. |
| Dual apps / Secure Folder clone | Accepted: clone usually can't see main-profile wallet notifications. |
| Modified APK | Server refuses tokens; Play Protect blocks sideloads with notification access. |
| Modified APK with all checks removed | Not fully preventable by any app; obfuscation and multiple gate call sites raise the effort. Accepted. |

---

## 14. Non-functional requirements
| Requirement | Target |
|---|---|
| Share → verdict (fast path) | ≤ 2 s on a mid-range phone (4 GB RAM, 2022) |
| Notification → ledger | inbox insert ≤ 1 s after post; ledger ≤ 1 s after app foreground |
| Listener reliability | survives app kill and reboot with the battery steps done; health indicator accurate within 1 min |
| Offline | all checking works in airplane mode; Pro works offline until its license expires; free checks work offline once this week's token is fetched |
| Token exchange | ≤ 2 s p95 on 4G; never blocks the check flow |
| Data integrity | all state changes transactional; no double link under rapid taps (disable buttons + transactional re-check) |
| Download size | ≤ 30 MB per device (AAB) |
| Accessibility | icon + text for every verdict; ≥ 48 dp targets; TalkBack labels on all actions; supports font scale up to 130 % without clipping |
| Localisation | English + Urdu (verdicts, paywall, limit message); RTL correct |

---

## 15. Field test (launch blocker)
Run on the owner's and sellers' phones with real (small) payments. Record answers in `docs/field_test.md`. Capture formats **manually**: screenshot the notification shade and the receipts, then transcribe them into fixtures with names, amounts, numbers and TIDs changed. **Never build a tool that records raw notification text**, even for testing. **Q1–Q5 and Q8 must be answered and real rules + fixtures added (status `VERIFIED`) before M8 ends. Without them PaidCheck does not work and must not be released.**

Notification test — JazzCash, Easypaisa, SadaPay, NayaPay, Meezan, HBL; same-network and cross-network (Raast/IBFT):
1. Which fields appear in the receiver's incoming notification (amount, TID, full sender name, digits)?
2. Does the sender's receipt TID equal the receiver's notification TID?
3. Does the buyer's receipt show the **payer** name (needed for composite match)?
4. Is the sender name ever truncated or masked?
5. With "hide sensitive content on lock screen" on, does the listener still get full text?
6. Does the listener survive battery management on Xiaomi/Oppo/Infinix/Samsung (Android 15–16)?
7. Does the wallet notification arrive when the wallet app was killed?
8. Exact package IDs for each app.
9. Play Integrity on target phones: is `appRecognitionVerdict` `PLAY_RECOGNIZED` for the Play-installed app; how often does `deviceIntegrity` fail?
10. Apply for Play Integrity device recall (beta) **[FAST-FOLLOW]**.

Seller conversations (5 bakers/boutiques): share of same-wallet vs Raast payments; past fake/reused screenshots and losses; current checking method and time; separate business phone and assistant?; commitment test: "Can I install a test version on your business phone next week?" — those sellers become closed testers (§19.3).

Impact: Q1–Q4 decide how often 🟢 vs 🔵 happens per rail. If receipts don't show the payer name (Q3), composite matching can't fire for that rail; those cases fall to "Sent before setup"/"No payment found yet", which is acceptable but must be stated on the store listing.

---

## 16. Testing and acceptance

### 16.1 Unit tests
- Normalisation (TID, names incl. masked, digits suffix rule, amounts incl. commas/decimals/PKR).
- Kotlin parser against every fixture; negatives produce nothing; listener ignores everything before consent; deny-listed packages never parsed.
- Receipt extractor against OCR-text fixtures (incl. WhatsApp-compressed images).
- **Tokens (app):** valid Pro token → Pro; one changed byte → no token; wrong `install` → none; expired → none; clock moved back 10 days doesn't extend `exp`; unknown `kid` → none; key list accepts old and new keys.
- **Server (`server/test/`, Google APIs mocked):** each `subscriptionState` → right status; `appRecognitionVerdict` ≠ `PLAY_RECOGNIZED` → refused; `requestHash` mismatch → refused; `linkedPurchaseToken` carries installs; 3rd install evicts oldest; `exp` = now+7d in first 7 days, then min(now+30d, subExp+3d); unacknowledged purchase gets acknowledged; free quota: first → 5, same install → same token, new install same week → 0, next Monday → 5, week from server clock; logs never contain request bodies; the prod configuration rejects `UNRECOGNIZED_VERSION` and `dev-test-` tokens. **[FAST-FOLLOW]** RTDN revocation → next refresh `not_pro`; bad Pub/Sub JWT rejected; voided-purchase cron marks revoked.
- **Gates (app):** 6th free check blocked; forged/old free token → no free checks; Edit after verdict creates a counted check; Check again with unchanged fields doesn't count; Payments rows not rendered on free plan; gates closed when signing cert/installer checks fail.
- **Network boundary:** fails if any file other than `license_client.dart` does networking or if a request has keys outside §12.6.
- **Demo:** every sample produces its expected verdict; no writes to `paidcheck.db`; no network calls.

### 16.2 Matcher test matrix (minimum)
| # | Scenario | Expected |
|---|---|---|
| 1 | TID + amount match, unclaimed, same network | 1 |
| 2 | TID match, amount differs | 7 `TID_AMOUNT_MISMATCH` |
| 3 | TID match, receipt amount unreadable | 7 |
| 4 | TID in used_receipts | 4 with used_at |
| 5 | Same image hash previously fulfilled, TID unreadable | 4 `IMAGE_REUSED` |
| 6 | TID match, payment claimed by another check | 5 |
| 7 | No TID; one unclaimed amount + name match in window | 2 |
| 8 | Case 7 but amount > ceiling | 2 with hold_dispatch |
| 9 | Case 7 but digits present on both and differ | 7 |
| 10 | Name differs by one letter | 7 (no fuzzy) |
| 11 | Name masked on either side | not composite → 6 or 7 |
| 12 | Two unclaimed composite matches | 3 with both IDs |
| 13 | Only composite match is claimed | 5 |
| 14 | Composite match outside window | 7 |
| 15 | Receipt time before ledgerStartAt, no match | 6 |
| 16 | Receipt time older than lookback, no match | 6 |
| 17 | Receipt time missing, no match | 7 |
| 18 | Receipt TID present but not in ledger, composite fits | 2 |
| 19 | Verdict 1, ConfirmOrder, same screenshot again | 4 |
| 20 | Two checks green on one payment; confirm first, then second | second ConfirmOrder aborts → 4 |
| 21 | LinkPayment on check A, then check B composite-matches same payment | 5, both on hold |

Plus property tests for the §9.3 invariants (fixed seed).

### 16.3 Debug-only test tools (absent from release builds)
In `android/app/src/debug/` and a debug-only Dart entry: a Notification Simulator screen posting placeholder-format notifications, and debug allowlist/rules for the app's own package and `com.android.shell` so `adb shell cmd notification post …` works while the app is force-stopped. `TESTING.md` lists the exact adb commands (grant listener access, post a test notification per format, force-stop). A release-build check confirms none of this is present.

### 16.4 Device and release checks
- Kill app → post notification → reopen: entry appears exactly once (also with the notification dismissed before reopening).
- Reboot → listener reconnects. Airplane mode → full check flow works.
- `FLAG_SECURE` blocks screenshots on Verdict and Payments (not in demo).
- logcat during 20 notifications shows no amounts, names or TIDs from the app process.
- Proxy capture (e.g. mitmproxy) of a full session: only the license host, only allowed fields.
- Works on at least one Xiaomi/Infinix/Tecno phone and one Samsung, both via a Play testing track.
- Urdu verdict screens render correctly (RTL, no clipping).
- Release AAB: no simulator code, no debug allowlist, no AD_ID permission, `targetSdk 36`.

---

## 17. Build plan
Weeks assume a start on Mon 26 Oct 2026; shift all dates together if needed.

| When | Milestone | Acceptance |
|---|---|---|
| Before Day 1 | **M0 Accounts** (owner): Play Console personal account + identity verification; payments (merchant) profile; Google Cloud project; Cloudflare account; GitHub Pages for the privacy policy; Play App Signing enabled when the app is created | All accounts active; app `com.paidcheck.app` created in Play Console |
| Week 1, days 1–2 | **M1 Skeleton** — Flutter app, Riverpod, drift schema (§6) + migrations, Kotlin module, channels (§5.1) stubbed, rule loading, bundled fonts, l10n scaffold, `targetSdk 36`; **UI kit + debug kit gallery (§10.6)** | Builds and runs; DB created; channel ping works; `flutter test` passes; kit gallery matches `design/components.png` and the §10.4 tokens |
| Week 1, days 3–5 | **M2 Notification ledger + consent** — listener (§7.1 incl. consent gate and active-notification catch-up), allowlist, deny list, parser, inbox, ingestion, dedupe, health status, debug simulator (§16.3); **minimal disclosure + consent screen**; release AAB uploaded to **closed testing** with ≥ 12 testers opted in | Ledger fills after app kill; nothing parsed before consent; fixture tests pass; no content in logs; Play Console setup tasks the dashboard requires for a testing release are done (privacy policy URL live, app access, ads, content rating, target audience, Data safety for the current build); closed test live (**14-day clock starts**). Until real rules exist, closed-test builds show no supported wallet apps — expected; the clock only needs opted-in testers. Update declarations whenever a later build changes what data is sent. |
| Week 2, days 1–3 | **M3 Matcher** — pure matcher, §16.2 matrix, invariants | All matcher tests green; matcher imports no DB/Flutter/channel code |
| Week 2, days 4–5 | **M4 Screenshot check** — `ShareActivity`, gallery, OCR, extractor, fast path, review form, edit-creates-new-check | Share from WhatsApp → verdict (fast path) ≤ 2 s; back returns to the chat |
| Week 3, days 1–3 | **M5 Verdicts & actions** — verdict screens (§9.1 copy), all §9.4 actions, Owner PIN, conflicts, history, payments, order confirmed, auto re-evaluation, Urdu strings for verdicts | Scenarios 19–21 work end-to-end; copy matches §9.1 exactly; each screen compared with its `design/screens` PNG (§10.6); golden tests added for approved screens |
| Week 3, days 4–5 | **M6 Onboarding, settings, demo** — full onboarding (§10.2), settings, privacy & data, delete data, retention, **demo mode (§10.5)** | Fresh install → set up without docs; every demo sample shows its verdict; onboarding, settings and paywall screens compared with their PNGs; golden tests added |
| Week 4, days 1–3 | **M7 Billing & licensing** — Play subscription, paywall, restore, license server (§13.4, §13.5, §13.7 non-fast-follow parts), `LicenseManager`, gates, trusted clock | Internal-test purchase unlocks Pro; airplane mode keeps Pro; edited/copied token fails; reinstall in the same week → 0 free checks; edit + check again counts; clock rollback changes nothing; re-signed debug build gets `app_not_recognized`; §16.1 token/server/gate tests pass |
| Week 4, days 4–5 | **M8 Hardening & release prep** — real rules from field test (§15), `FLAG_SECURE`, backups, network/logcat audits, accessibility, docs (`privacy_policy.md`, `data_safety.md`, `app_access.md`, `store_listing.md`, `play_checklist.md`), store assets (§19.2) | §16.4 passes; every §12.1 row ticked in `docs/play_checklist.md`; no `PLACEHOLDER` rules for any package shown to users |
| Week 5 | **M9 Release** (§19.5) | Production access granted; v1.0 submitted, approved and live |
| Weeks 6–7 | **Fast-follow v1.0.1** (§19.6) | Shipped as an update |

---

## 18. v2 backlog (do not build in v1)
- Counter Mode: second paired phone receiving verified amount + time only; voice announcements. Only after paying sellers ask.
- Receiver-account check: warn if the receipt's receiver doesn't match the seller's own accounts.
- Full Urdu UI (beyond verdicts, paywall and limit message).
- Export ledger for bookkeeping (Owner PIN; no verdict images).

---

## 19. Release to Google Play

### 19.1 Release build
- Android App Bundle (`.aab`), never APK, for Play uploads.
- **Play App Signing** on; the upload key lives outside the repo (keystore path and passwords via environment variables or a git-ignored `key.properties`).
- `versionCode` increments on every upload (`yyMMddNN` scheme, e.g. 26110301); `versionName` `1.0.0`, `1.0.1`, …
- R8/minify on; keep rules for ML Kit, Billing, Play Integrity and drift; test the release build, not only debug.
- Release flavour excludes all debug tools (§16.3).

### 19.2 Store listing (draft in `docs/store_listing.md`)
- **App name** (≤ 30 chars): "PaidCheck: Payment Checker". No wallet/bank names.
- **Short description** (≤ 80 chars): "Check payment screenshots in 2 seconds. Catch reused and edited receipts."
- **Full description** (≤ 4000 chars): what it does; who it's for; how it works in 3 steps; "Works with JazzCash, Easypaisa, SadaPay, NayaPay and bank alerts on this phone"; privacy promise (§10.1); free vs Pro; what it can't do (it only sees payments that arrive as notifications on this phone; bank transfers can take minutes); "PaidCheck is independent and not affiliated with JazzCash, Easypaisa or any bank."; support contact. No claims of 100% protection.
- **Graphics:** icon 512×512 PNG; feature graphic 1024×500; 4–8 phone screenshots from demo mode (Payment received, Screenshot already used, Amount doesn't match, Home, Payments) with short captions; optional 30–60 s video from demo mode (YouTube link).
- **Category:** Business. **Contact:** support email (required), privacy policy URL.

### 19.3 Testing tracks
- **Internal testing:** for the owner's own phones; instant updates; used for billing tests with license-tester accounts (Play Console → License testing).
- **Closed testing:** from M2. **≥ 12 testers opted in for 14 consecutive days** (personal accounts created after 13 Nov 2023 need this before production). Testers: the field-test sellers, their assistants, classmates. Keep them engaged with weekly builds and a feedback form; the production-access application asks about testing.
- **Production:** apply from the Play Console dashboard once the 14 days are met.

### 19.4 App content declarations (Play Console → App content)
Privacy policy URL · Ads: none · App access: "Some functionality is restricted" with the reviewer instructions below · Content rating questionnaire · Target audience 18+ · Data safety (§12.12) · Financial features declaration (§12.1) · Advertising ID: not used · Government app: no · News app: no · Health: no.

**Reviewer instructions (`docs/app_access.md`, pasted into App access):**
> PaidCheck checks payment screenshots against payment notifications that arrive on the phone from mobile wallet apps used in Pakistan (JazzCash, Easypaisa). Reviewers usually won't receive such payments, so the app includes a demo mode with sample data:
> 1. Open the app → on the Welcome screen tap "Explore with sample data".
> 2. Tap any sample screenshot to see the verdict it produces (each sample shows a different result).
> 3. Tap "Simulate incoming payment", then check the "Waiting" sample again to see it change to "Payment received".
> Notification access is only used after the in-app disclosure and consent screen. No login is required. Pro can be tested with a license-tester account.

### 19.5 Go / no-go checklist (all must be true)
- [ ] Real, field-tested rules for every wallet app shown to users; no `PLACEHOLDER` rules exposed.
- [ ] §16.2 matrix and §16.1 tests pass; §16.4 device and release checks pass.
- [ ] Every §12.1 row ticked in `docs/play_checklist.md`.
- [ ] Privacy policy live at its URL and matching the app, disclosure and Data safety.
- [ ] Demo mode works from a fresh install with no permissions granted.
- [ ] Store listing, graphics and screenshots uploaded; App access instructions filled.
- [ ] Subscription `paidcheck_pro` / `monthly` active at PKR 1,000; test purchase and restore verified with a license tester.
- [ ] License server deployed with production secrets; `/v1/license` and `/v1/free-quota` verified against the production package.
- [ ] Closed test has had ≥ 12 testers for 14 consecutive days; production access granted.
- [ ] Release AAB: `targetSdk 36`, no debug code, no AD_ID permission, signed with the upload key.

Rollout: production release at 100 % (small user base); watch Play Console vitals (crashes, ANRs) and reviews daily for the first two weeks.

### 19.6 Launch scope vs fast-follow
| Required for v1.0 launch | Fast-follow v1.0.1 (within ~2 weeks) |
|---|---|
| Everything in §2.1 except the right-hand column | RTDN refund/revocation endpoint + voided-purchases cron (§13.4) |
| Pro license with integrity check, install binding, 7-day first-week licenses | Play Integrity device recall bit (§13.5) |
| Per-phone weekly free-check tokens | Urdu strings if native-speaker review wasn't finished for launch (§10.1) |
| Demo mode and reviewer instructions | Free-trial offer (only if the field test shows it helps) |
| Real rules for at least JazzCash and Easypaisa | Real rules for remaining wallets/banks as field data arrives |