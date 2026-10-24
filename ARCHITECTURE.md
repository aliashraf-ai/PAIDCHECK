# PaidCheck — Architecture contract

This is the contract the architecture review enforces. `test/architecture_test.dart`
checks the dependency rules below on every `flutter test` run; a violation fails the build.

The folder layout is the one in PRD §5.2 (the PRD wins over a "cleaner" layout). Each folder
is tagged with a **layer**. Dependencies point inward only:

```
presentation (ui)  →  application (state, actions)  →  domain  ←  data (db, platform)
```

`data` implements interfaces owned by `domain`/`application`; `domain` never imports `data`.

## Layers

| Layer | May import | Must not import |
|---|---|---|
| **domain** | `dart:core`, `dart:convert`, `dart:math`, other domain files | `package:flutter`, `package:drift`, `package:flutter_riverpod`, `dart:io`, `dart:ui`, any platform channel, anything from data / application / presentation |
| **data** | domain, `drift`, `path_provider`, `flutter_secure_storage`, `flutter/services.dart` | application, presentation |
| **application** | domain, data **interfaces / repositories**, `flutter_riverpod` | `package:flutter/material.dart`, presentation, `package:drift` (SQL stays in data) |
| **presentation** | application (providers, actions), domain models, `flutter` | `package:drift`, `lib/core/db/`, `lib/bridge/`, `lib/ledger/` (repositories are reached through providers) |

Cross-cutting rules (all enforced by tests where marked ✔):

- ✔ The matcher is a pure function. No I/O, no clock, no randomness, no Flutter.
- ✔ UI never touches SQLite or drift; all data access goes through repositories.
- ✔ Only `lib/billing/license_client.dart` may do networking (`dart:io` HttpClient, `package:http`, `dio`, sockets).
- ✔ `lib/billing/` must not import `ledger/`, `check/`, `matcher/`, `demo/`, `core/db/`.
- ✔ No source file over ~300 lines (generated `*.g.dart` excluded).
- ✔ Raw notification text is never stored, logged, printed or passed beyond the parser.
- Platform code (notification listener, `FLAG_SECURE`) sits behind interfaces so logic is testable without Android.

## Module map

Review order = build order: inner layers first.

| # | Module | Folders / files | Layer | Responsibility | Allowed dependencies |
|---|---|---|---|---|---|
| 1 | **core / domain models** | `lib/core/models/`, `lib/core/money.dart`, `lib/core/names.dart`, `lib/core/time.dart` | domain | Entities, enums, value objects and normalisation rules shared by every other module. | none (Dart SDK only) |
| 2 | **notification parser** | `android/.../listener/`, `android/.../inbox/`, `assets/rules/notification_rules.json`, `lib/core/rules_validator.dart`, `lib/core/allowlist.dart` | data (Kotlin) | Turns an allow-listed wallet/bank notification into amount, TID, sender name/digits, time. Nothing else leaves it. | Kotlin: Android SDK, `org.json`. Dart side: domain, `flutter/services.dart` |
| 3 | **ledger storage** | `lib/core/db/`, `lib/ledger/`, `lib/bridge/` | data | Drift schema + migrations, repositories, inbox ingestion, native bridge. The only code that talks SQLite. | domain, drift |
| 4 | **matcher** | `lib/matcher/` | domain | `match(receipt, ledger, used receipts, prior checks, settings, clock) → Verdict`. Pure. | module 1 only |
| 5 | **screenshot OCR** | `lib/check/` | domain (extractor, rules) + data (OCR engine behind `OcrEngine` interface) | OCR text → `ReceiptFields`. Never guesses; never keeps the image or full text. | module 1; engine impl: ML Kit |
| 6 | **licensing** | `lib/billing/` | domain (token verify, plan gate) + data (license client) | Signed plan tokens, free-check quota, `PlanGate`. Isolated from payment data. | module 1 only; network only in `license_client.dart` |
| 7 | **state management** | `lib/state/`, `lib/actions/` | application | Riverpod providers, check flow, DB-transactional actions (§9.4). | domain, data repositories |
| 8 | **UI screens** | `lib/ui/`, `lib/main.dart` | presentation | Screens and the kit. Renders view models, reports intent. | state, domain models |

## Platform interfaces

| Concern | Interface (domain/application) | Implementation (data) |
|---|---|---|
| Notification listener health & settings | `ListenerBridge` | `PaidCheckBridge` (MethodChannel) |
| Window secure flag | `SecureWindow` | `PaidCheckBridge.setSecure` (MethodChannel → `FLAG_SECURE`) |
| OCR | `OcrEngine` | `MlKitOcrEngine` |
| Owner PIN | `PinStore` | `SecurePinStore` (flutter_secure_storage) |
| Clock | `Clock` (`int now()`) | system clock; trusted clock in licensing |
| Kotlin: posted notification pipeline | `NotificationSource`/`ConsentStore`/`PackagePolicy` | Android SharedPreferences / `StatusBarNotification` adapters |

## Notification parser: runtime language

PRD §5/§7.1 puts the parser in **Kotlin** because the listener runs while the Flutter engine is
not running. The review brief says "pure Dart"; the PRD wins here. The parser is a pure Kotlin
class (no Android types), driven by `assets/rules/notification_rules.json`, and is exercised by
the shared fixtures from both languages.
