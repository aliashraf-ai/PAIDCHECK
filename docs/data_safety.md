# PaidCheck — Data Safety Declaration

Draft for the Google Play Data Safety form (PRD §12.10). It describes what the shipped app does: the license-key version of licensing, with a small Cloudflare Worker as the only server.

## The rule

**Payment data never leaves the phone.** Amounts, transaction IDs, sender names, sender digits, notification text, balances, ledger rows, check results and screenshots are processed on the device only. Under Play's definition, data that is only processed on the device is not "collected", so none of it is declared below.

## What reaches the license server (declared)

Sent over HTTPS to one host, only for the weekly free-check count and for Pro license keys (`lib/billing/license_client.dart`, the only file that uses the network):

| Data type (Play category) | What exactly | Collected | Shared | Required | Purposes |
|---|---|---|---|---|---|
| Device or other IDs | Hashed device ID: `sha256("paidcheck-device-v1:" + ANDROID_ID)`, sent on the free-check call. The raw Android ID is never sent. | Yes | No | Yes (free plan) | App functionality; Fraud prevention, security and compliance |
| Device or other IDs | Install ID: a random 128-bit value made on first launch, stored in secure storage | Yes | No | Yes | App functionality; Fraud prevention, security and compliance |
| Device or other IDs | License key: an access code the developer issues (only when the owner uses Pro: sent when the key is entered and each time the app opens while online, to check it is still valid) | Yes, if the owner uses Pro | No | No (Pro only) | App functionality |

On the server (Workers KV): license keys, the hashed device ID and the install ID are all stored only as HMACs (the raw install ID is never stored, and the admin page shows only a short prefix of its hash); free-check records expire after 8 weeks; the connecting IP is used only for rate limiting, stored as a one-way hash for at most one hour. No request bodies are logged. A service provider (Cloudflare) hosts this on the developer's behalf, which Play does not count as "sharing".

**Not collected:** Financial info (no Play purchases in this version, so no purchase history), Personal info (no name, email, phone number, accounts or login), Location, Contacts, Messages and emails (no SMS, messaging or email notifications are read), Photos and videos (screenshots are read on the device and not kept; only a SHA-256 fingerprint stays on the phone), Audio, Files and docs, Calendar, Health, Web browsing, Advertising ID.

## Data handling

- **Encrypted in transit:** HTTPS only; the Android network security config trusts one host and nothing else, and cleartext is off.
- **Not shared** with third parties; **not used** for advertising, analytics or personalisation.
- **Payment data stays on the phone**, in two private databases in the app's own storage. Cloud backup and device-to-device transfer are off (`android:allowBackup="false"`).
- **Deletion on the phone:** Settings > Privacy & data > Delete all PaidCheck data (Owner PIN), Android "Clear data", or uninstall.
- **Deletion on the server:** free-check records expire after 8 weeks. A license record is removed on request to the contact address in the privacy policy. Deleting phone data does not reset the free-check count (it is per phone by design, PRD 13.1).

## Notification data

- PaidCheck reads incoming notifications from user-selected wallet and bank apps only.
- Only structured fields are extracted: payment amount, transaction ID, sender name, sender phone digits, and timestamp.
- Raw notification text, account balances, OTPs, and promotional content are never stored, logged, or transmitted.
- No SMS, messaging app or email app notifications are read. They are on a fixed block list that no setting can override.

## For Ali to confirm in Play Console

- Play has no category for a license key. "Device or other IDs" is the closest; check it against the current form wording.
- The IP address is handled by Cloudflare's network on every request, and by the Worker only as a one-hour hashed counter. Decide whether to describe it in the form as well as the privacy policy.
