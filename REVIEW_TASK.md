# PaidCheck: Autonomous Architecture Review

Pause feature work. Do a full, autonomous architecture review and fix of PaidCheck, module by module. Don't ask me questions. Keep going until every module passes.

## Setup
1. Read PRD.md and the whole lib/ and test/ trees.
2. Make sure git is clean, then create branch `refactor/architecture-pass`.
3. Write ARCHITECTURE.md: module map (each module, folder, one-line responsibility, allowed dependencies). This is the contract you enforce. Commit it.
4. Create REVIEW_LOG.md. Append to it after every module.

## Module order
core/domain models → notification parser → ledger storage (SQLite) → matcher → screenshot OCR → licensing → state management → UI screens.
Always fix inner layers before layers that depend on them.

## Loop for each module
1. Audit against every rule below and against the PRD.
2. Fix every violation inside that module. Add missing tests.
3. Run `flutter analyze` (zero warnings) and `flutter test` (all green). If either fails, fix and rerun. Never move on with a red build.
4. Re-audit once more. Repeat until clean.
5. Commit: `arch(<module>): <summary>`.
6. Append to REVIEW_LOG.md: verdict, what was wrong, what changed, tests added, anything deferred and why.

## Architecture rules
- Layers: presentation → application/state → domain → data. Dependencies point inward only. Domain has no Flutter, sqflite or platform-channel imports.
- The 7-state matcher is a pure function (parsed receipt, ledger rows, settings, clock → one verdict). No I/O. Every one of the 7 states has unit tests, plus edge cases: no TID never gives green; exact case-insensitive name match only, no fuzzy; time-window boundaries; value ceiling turns Blue into Hold; claimed payment → Conflict; fulfilled TID → Already Fulfilled; pre-install → grey.
- Notification parser is pure Dart, per package, returns only amount, transaction_id, sender_name, timestamp. Raw text is never stored, logged, printed or passed beyond the parser. Parse errors log only package name + length/format mask. Add a test proving balances in raw text never reach storage.
- Listener filter allows only wallet/bank packages. No SMS apps, ever.
- Platform code (NotificationListenerService, FLAG_SECURE) sits behind interfaces so logic is testable without Android.
- UI never touches SQLite; all data access goes through repositories.
- Schema matches PRD §6.2 exactly, including `parent_check_id` and `counted` on `screenshot_checks`. Use a proper migration, not drop-and-recreate.
- No network calls except the license server.
- No file over ~300 lines; no class with two jobs.
- Verdict screens use FLAG_SECURE and have no share action.

## When PRD and code disagree
Follow the PRD. If the PRD is ambiguous or contradicts itself, pick the safer option (never shows green wrongly, never leaks data), do it, and record it in REVIEW_LOG.md under "Decisions for Ali to confirm". Don't stop to ask.

## Never
- Delete or weaken a test to make it pass.
- Add packages without noting why in REVIEW_LOG.md.
- Change matcher behaviour beyond what the PRD says.
- Touch features outside this review (Urdu, demo mode, etc.).

## Finish
When all modules pass, run analyze and tests across the whole project, then write a summary at the top of REVIEW_LOG.md: per-module verdicts, total tests, matcher and parser coverage, and the "Decisions for Ali to confirm" list.