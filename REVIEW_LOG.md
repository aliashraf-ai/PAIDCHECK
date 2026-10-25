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
