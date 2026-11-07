# PaidCheck — Privacy Policy

_Last updated: October 2026_

## What PaidCheck does

PaidCheck helps Pakistani sellers verify advance payments. It reads incoming payment notifications from wallet and bank apps you select, and matches them against buyer screenshots to confirm real payments.

## The short version

**Your payment data never leaves your phone.** Amounts, transaction IDs, sender names, notification text, balances and screenshots are read and kept on your phone only. The only thing PaidCheck ever sends over the internet is the small set of items listed under "What goes to the license server" below, and only for the free-check count and for Pro license keys.

## What we read

PaidCheck reads notifications **only** from wallet and bank apps you explicitly enable (such as JazzCash, Easypaisa, SadaPay, NayaPay, and selected banks). We **never** read SMS, WhatsApp, any messaging app or any email app notifications. Those apps are on a fixed block list that no setting can override.

## What we keep on your phone

From each incoming payment notification, we extract and store **only**:
- Payment amount
- Transaction ID
- Sender name
- Sender phone digits (if shown)
- Notification timestamp

From each screenshot you check, we keep the details you confirmed (amount, transaction ID, sender name, time), the verdict, and a fingerprint (SHA-256 hash) of the image so the same screenshot cannot be used twice.

We **never** store:
- Your account balance
- Raw notification text
- OTP codes
- Promotional messages
- Screenshots or images (only the fingerprint)

Screenshots are read on your phone with on-device text recognition. The image and the text read from it are not saved and not sent anywhere.

## What goes to the license server

PaidCheck has one small server, the license server. The app contacts it for two things only: counting your free checks each week, and activating or renewing a Pro license key. Nothing else uses the internet. The app talks to that one address over HTTPS and nowhere else.

What is sent:

| What | Why |
|---|---|
| **License key** (only if you use a Pro key: when you enter it, and each time the app opens while online) | To confirm the key is valid and not switched off, and to tie it to one phone. |
| **Install ID** (a random value made when you first open the app; it changes if you clear the app's data) | To bind a key to your phone and to make the signed license work only on that phone. |
| **Hashed device ID** (a one-way scrambled value made from your phone's Android ID; the real Android ID is never sent) | To count free checks per phone, so clearing data or reinstalling does not reset them. |

What the server keeps:
- For a license key: the key and the install ID it is bound to are stored only in scrambled (HMAC) form, together with a label the developer gave the key, when it was created, whether it is revoked, and when it was last used.
- For free checks: the hashed device ID and the install ID are both scrambled again (HMAC) before storing, with the week, how many free checks were used, and the first and last time used. These records expire automatically after 8 weeks.
- The raw install ID is not stored on the server. The developer's admin page shows only a short prefix of the scrambled value.
- Your connection's IP address is used only to slow down repeated wrong-key attempts. It is stored as a one-way hash for at most one hour.
- The server does not log request contents.

What is **never** sent: payment amounts, transaction IDs, sender names, phone numbers, notification text, balances, ledger entries, check results, screenshots, your Owner PIN, or the list of apps you listen to. We run no analytics and show no ads.

If you never use a license key and never run a free check, nothing is sent at all. Checking a payment works without internet once a check is allowed; a free check needs a connection once so it can be counted.

## Your control

- You choose which apps PaidCheck can read notifications from, and you can change it in Settings.
- **Settings > Privacy & data > Delete all PaidCheck data** (Owner PIN required) removes payments, checks and settings from your phone. You can also clear data in Android Settings > Apps > PaidCheck > Clear Data. Uninstalling PaidCheck removes all data stored on your phone.
- Deleting data on your phone does not give back used free checks, because they are counted per phone on the license server. The free-check record there expires on its own.
- To ask for a license record to be deleted, contact us at the address below.

## Contact

For questions about this privacy policy, contact: [placeholder@email.com]

_This policy matches the disclosure shown during PaidCheck setup._
