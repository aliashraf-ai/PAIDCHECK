# Notification Fixtures

Fixtures for the **specific, verified rules** in `assets/rules/notification_rules.json`
(PRD §7.3, §15.1). Each one carries the rule it must hit and the fields it must
give. All fixtures use **fake names, fake amounts, fake phone and account
numbers, fake TIDs**, even when the shape comes from a real notification.

There are no placeholder rules: only verified rules and the generic extractor
read notifications. Wallets with no verified rule (Easypaisa, SadaPay, Meezan,
HBL) have no rule fixtures here; their formats are covered by
`test/fixtures/generic/`.

Optional `expected` keys beyond the fields:

- `network`: the network the parsed payment must carry (a rule can override the
  package's, e.g. `raast`).
- `must_not_capture`: text that must appear in no captured field, such as the
  receiving account's own number.
- `absent`: fields the notification does not give at all, which must come back
  empty (`tid`, `digits`, `name`).
- `rejected_by`: for a notification that is not a credit, the id of the
  `action: "reject"` rule that must recognise it (for example an outgoing
  payment). Any other fixture must not be rejected.

Both the Dart test (`test/notification_parser_fixtures_test.dart`) and the
Kotlin test (`NotificationParserTest`) run every fixture.

See individual .json files in this directory.
