# Generic extractor fixtures

Shared by both implementations of the generic fallback extractor: the Dart one
(`lib/check/generic_extractor.dart`, used for receipts) and the Kotlin one
(`GenericExtractor.kt`, used for notifications). Both read the same vocabulary
file, `assets/rules/generic_rules.json`, and both must agree on every fixture.

All fixtures use **fake names, numbers and TIDs**, even when the shape comes
from a real notification. Fake names avoid the label words (`Sender`, `From`):
an unlabelled "Test Sender Name" would look like a label to the extractor.

Each fixture has a `package`, a `title` and `text`, and `expected`:

- `credit: true` with the fields it must give (`amount`, `name`, `tid`,
  `digits`, `network`; `network: null` means the app's own), and `absent` for
  fields that must come back empty.
- `credit: false` with `incoming`: the direction the text reads as, so a
  rejected sent/paid text and an incoming text with no name or TID can be told apart.
- `verified_rule`: a specific verified rule exists for this shape and must win
  over the generic reading (the Kotlin parser test checks the rule id).

Receipts (12-hour times, the buyer's own "sent to", balance lines) are tested
in `test/check/generic_extractor_test.dart`.
