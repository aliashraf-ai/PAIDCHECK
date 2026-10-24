# PaidCheck — Data Safety Declaration

Draft for Google Play Data Safety form (§12.10).

## Data collected

| Data type | Collected | Shared | Purpose |
|---|---|---|---|
| Financial info (payment amount, transaction ID, sender name) | Yes | No | App functionality — payment verification |
| App interactions (checks performed, verdicts) | Yes | No | App functionality |
| Device identifiers | No | No | — |

## Data handling

- **Processed on-device only.** No data is transmitted off the device.
- **Not shared** with any third parties.
- **Not used** for advertising, analytics, or personalisation.
- **Encryption at rest:** Android default encryption (no additional app-level encryption beyond the OS).
- **Deletion:** User can clear app data at any time via Android settings to delete all stored payment data and checks.

## Notification data

- PaidCheck reads incoming notifications from user-selected wallet and bank apps only.
- Only structured fields are extracted: payment amount, transaction ID, sender name, sender phone digits, and timestamp.
- Raw notification text, account balances, OTPs, and promotional content are never stored, logged, or transmitted.
- No SMS or messaging app notifications are read.
