# PaidCheck audit — 2026-10-29, branch refactor/architecture-pass @ 7fc8264

No code was changed. This file is the only addition. `REVIEW_TASK.md` was already modified before the audit.

## 1. Test runs
| Suite | Result |
|---|---|
| `flutter analyze` | 0 issues |
| `flutter test --coverage` (32 test files) | 305 pass, 0 fail |
| Kotlin `:app:testDebugUnitTest --rerun-tasks` (11 files) | 48 pass, 0 fail, 0 skipped |
| Server `npm test` (node --test) | 4 pass, 0 fail |

Line coverage (lcov, all files under each folder):
| Folder | Lines hit / total | % |
|---|---|---|
| lib/matcher | 74 / 74 | 100.0 |
| lib/check | 434 / 472 | 91.9 |
| lib/billing | 139 / 184 | 75.5 |
| lib/core | 1391 / 3655 | 38.1 |
| lib/core excluding generated `db/database.g.dart` (722 / 2824) | 669 / 831 | 80.5 |

Other folders: actions 94.2, ledger 100, ui 57.3, state 20.9, bridge 17.6.
bridge and state are mostly platform channels and providers, which the unit tests do not run.
The Kotlin and server suites have no coverage tooling, so no figure is given.
Nothing was run on a device or emulator for this audit.

## 2. Verdict matrix
"Device" means a run on a physical phone. The repo records none. Emulator use was limited to the
Needs-attention flow and the debug notification simulator, done by hand and not recorded as a test.

| # | Verdict | Test that proves it | Device |
|---|---|---|---|
| 1 | VERIFIED_MATCH | matcher_test 1 (TID+amount), 2 (mismatch never green), 15 (3,000-case invariant); check_flow_test 2 | No |
| 2 | LIKELY_MATCH | matcher_test 7, 8, 10, 11 (hold-dispatch); check_flow_test 2, 3; receipt_rows_test 3 (acceptance sample) | No |
| 3 | MULTIPLE_CANDIDATES | matcher_test 12 | No |
| 4 | RECEIPT_ALREADY_FULFILLED | matcher_test 3, 4, 5, 13; check_flow_test 3 | No |
| 5 | CONFLICT_ALREADY_CLAIMED | matcher_test 6, 13; check_flow_test 6; needs_attention_test | Emulator (manual, Needs attention only) |
| 6 | PREDATES_LEDGER | matcher_test 14 | No |
| 7 | NO_PAYMENT_FOUND (+ amount mismatch, tracking gap) | matcher_test 2, 14; check_flow_test 2; tracking_test | No |

All seven screens are rendered with PRD copy and actions in check_ui_test 7 and the verdict copy test (widget tests, not a device).
PRD §10.5 asks for each bundled sample to produce its verdict on device. No such samples exist (see §3).

## 3. PRD trace
| Requirement | Status | Evidence |
|---|---|---|
| Notification listener, consent gate, allowlist, deny list | Done | NotificationPipelineTest, DenyListAndMaskTest, RaastRuleTest |
| Rules-driven parser (§7.3) | Partial | 3 verified rules (§5); Easypaisa, SadaPay, Meezan, HBL have none |
| Ingestion with dedupe and ack ordering (§7.4) | Done | inbox_ingestor_test, data/ingestor_test, D8 |
| Screenshot intake: share from WhatsApp, gallery pick | Done (code) | ShareActivity in manifest; not run from real WhatsApp in any recorded test |
| OCR, extraction, review form (§8) | Partial | screenshot_ocr_test, receipt_rows_test; all 6 receipt rule sets are still `PLACEHOLDER`; the generic extractor and label lists do the work |
| Check again / edit (§8.4) | Done | check_flow_test 5 |
| Matcher, 7 verdicts, strict order (§9) | Done | matcher_test 1–15 |
| Actions: confirm, link, reject, unlink, log TID, conflict resolve (§9.4) | Done | check_flow_test 3, 4, 6 |
| Needs attention dismiss/resume | Done (beyond PRD) | needs_attention_test, emulator run |
| Owner PIN: salted hash, 5 tries then 60 s lockout (§12.10) | Partial | pin_service.dart implements salted hash, 5 tries, 60 s lockout; no test covers hashing or lockout (PinService appears only in needs_attention_ui_test) |
| Onboarding: trust, disclosure, consent, wallets, battery, business phone | Done | ui_layout_test (renders); battery and restricted-settings pages added in module 8 |
| Demo mode with sample data (§10.5, "required for launch") | Missing | no DemoDb, no assets/demo, no "Explore with sample data" entry; only a banner widget and a debug-only design gallery |
| Urdu verdict screens (§10.1) | Missing | no .arb files, no Locale/RTL code in lib |
| Settings: rules, wallet apps, PIN, privacy, License, About | Partial | present; language row has nothing behind it; privacy-policy link constant is empty |
| Free tier: 5 per phone per week | Done | licensing_test 2, server test "free checks" |
| Pro via Google Play Billing, purchase-token verification (§13) | Missing | no `in_app_purchase` dependency, no purchaseToken or integrity code in lib or server. Pro is an admin-issued license key (activate/refresh/revoke), which is not what the PRD specifies |
| License server: signed 7-day token, HMAC storage, revoke, rate limit | Done | server tests 1–4, licensing_test 1, 3 |
| Retention 180/365 days, delete all | Done | data/lifecycle_test |
| `allowBackup=false` plus dataExtractionRules (§12.9) | Partial | allowBackup=false set; no `dataExtractionRules` or `fullBackupContent` in manifest |
| `<queries>` allowlist only, no QUERY_ALL_PACKAGES | Done | manifest; NotificationRulesTest checks it equals the rule file |
| No AD_ID, no SMS permissions | Done (release merged manifest) | build/…/merged_manifest/release: INTERNET only |
| Release signed with upload key, AAB checks (§19.1) | Missing | `release` uses `signingConfig = debug` in build.gradle.kts |
| `docs/play_checklist.md`, `docs/store_listing.md` | Missing | files not present |
| Field test (§15) | Missing | `docs/field_test.md` is an empty template |

## 4. Security and privacy
| Check | Result | Evidence and limits |
|---|---|---|
| Raw notification text never stored | Pass | ParsedNotification and inbox hold only fields (InboxSchemaTest, NotificationPrivacyTest, ingestor test "extra fields never reach the ledger"); toString is redacted on all result types |
| Raw text never logged | Pass, thin | The only Log call is `Log.w` with package, length and a letter/digit mask (FormatMask). It also runs in release. `privacy_lint_test` is a text scan for variable names, not a behaviour test. logcat over 20 notifications (§16.4) was never done |
| OCR text | Pass | The raw box is `kDebugMode` only (review_screen.dart:188, check_providers.dart:48). Image bytes are not persisted; the temp file is deleted in `finally` |
| Only wallet packages read | Pass | WalletPackagePolicy: deny list first (SMS, messaging, email), then enabled wallet packages; debug allowlist is empty in release. Tests: RaastRuleTest, GenericExtractorTest (email apps read 0 times) |
| Own account never captured | Pass for known shapes | Raast rule takes digits from the sender's `AC ***…` only; fixtures assert the owner's 0300… number is in no field. A format the owner's number is not labelled in is not covered. The generic extractor refuses own-side masks |
| Network only to the license server | Pass | architecture_test: only license_client.dart uses dart:io HttpClient and sends only {key/deviceKey, installId}; network_security_config trusts only paidcheck-license.paidcheck.workers.dev. Proxy capture (§16.4) not done. PRD's allowed fields include purchaseToken and integrityToken, which are not used |
| Secrets not in repo | Pass | `.dev.vars` is git-ignored; no keystore or .env tracked; wrangler.toml has only the KV id and key id; public key is in source (public by design) |
| FLAG_SECURE on Verdict and Payments | Pass in code | secure_scope.dart used by verdict_screen and payments_screen; check_ui_test 7 asserts set/clear. Native `setSecure` in HostChannels.kt. adb screencap came back black during earlier work. Not tested through a screen recorder or Recents |
| Release has no debug UI | Pass, by static checks | Kotlin debug/release source sets with empty stubs; Dart UI behind `kDebugMode`. Release merged manifest has no POST_NOTIFICATIONS. No release APK was inspected for this audit |
| Cleartext traffic | Pass | `usesCleartextTraffic=false`, cleartext off in config |

## 5. Real-sample status
| Wallet | Notification | Receipt |
|---|---|---|
| JazzCash | VERIFIED: Raast incoming (amount, name, sender digits, TID, Raast) and Raast outgoing (reject) | generic + PLACEHOLDER labels |
| NayaPay | VERIFIED: incoming (amount + name only, no TID, so never Verified) | generic + PLACEHOLDER labels |
| Easypaisa | no rule; generic reader gives amount + name only | PLACEHOLDER |
| SadaPay | no rule; generic reader gives amount + name only | PLACEHOLDER |
| Meezan, HBL | no rule; generic reader gives amount + name only | PLACEHOLDER |

Only one real receipt has been seen (a Raast transfer). Only the JazzCash Raast TID is expected to match.
In the real sample the receipt TID (6ae23f…) differs from the JazzCash notification TID (728504988215),
so that pair can only reach Likely Match, never Verified.

## 6. Known risks, ranked by impact on a live demo
1. **No demo mode.** A reviewer or customer with no live payments cannot see any verdict. Required for launch by §10.5 and Play review.
2. **TID mismatch between receipt and notification.** Verified (green) needs equal TIDs. The one real sample pair does not have them, so the best result is Likely and the owner must confirm.
3. **Likely depends on an exact full name, and OCR must read the name.** A different spelling, a missing Source Acc. Title row, or a layout ML Kit splits oddly gives No Payment Found. The rows rebuild is tested only on a synthetic two-column layout, not on real ML Kit boxes.
4. **Listener survival.** Tracking gaps are logged and shown, but no Xiaomi/Infinix/Tecno/Samsung run is recorded (field_test.md Q6 blank). A killed listener means no payment is recorded.
5. **Pro is not purchasable.** No Play Billing. The paywall only works with an admin-issued key. Fine for a private demo, not for release.
6. **Only JazzCash and NayaPay notifications are verified.** Other wallets give name + amount only (never green); a wallet whose text the generic reader cannot parse is silently missed.
7. **Receipt rules are all PLACEHOLDER**, so extraction relies on common labels. Any receipt without those labels yields an empty form for manual entry.
8. **Urdu missing**, so the verdict screens are English only.
9. **Release signing uses the debug key; no store assets or Play checklist.** Blocks any Play track.
10. **Empty `AppLinks`** (privacy policy, demo video, source, LinkedIn): the UI says "not published".
11. **No `dataExtractionRules`** (§12.9), only `allowBackup=false`.
12. **Test gaps:** UI 57%, state 21%, bridge 18% covered. The native listener to inbox to Dart ingest path is covered per side but not end to end in an automated test.

## 7. Decisions that differ from the PRD
| ID | PRD said | Built |
|---|---|---|
| D1 | No INTERNET permission in M1 | Later added for the license server only (matches PRD §12.6). D1 text is out of date |
| D5 | Debug tools by flavor or source set | Source sets (matches PRD); Dart side uses `kDebugMode` |
| D6, D7 | not specified | per-rule network and safe regex groups; implementation detail |
| D9 | Figma wins on layout, PRD wins on copy | Followed; five copy overrides listed in D9 |
| D10 | Slider range 0–1,000,000 | Slider 1,000–20,000, grows to the stored value |
| D11 | Billing, links, H3 | Billing buttons show a snackbar; links empty; later work made Pro a license key. D11 is out of date |
| D12 (approved 2026-10-29) | §7.3 and §19.5: no `PLACEHOLDER` rules, release refuses unverified packages | All PLACEHOLDER notification rules deleted; every wallet is read via the generic extractor (amount + name, never a TID) |

Differences not recorded in DECISIONS.md:
- Pro uses license keys and an admin console, not Play Billing and purchase tokens (§13).
- The request body sends `deviceKey` and `installId` only; `integrityToken` and `purchaseToken` are absent.
- Receipt payer name is read only from sender-side labels. The PRD did not say which labels; a bare name line is no longer used (this session).
- The PRD's `INTERNET`-only-via-`license_client.dart` rule holds. `dart:io` is also used by `mlkit_ocr_engine.dart` and `database.dart` for files, not sockets.
