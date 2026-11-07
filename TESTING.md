# PaidCheck Testing Guide (Milestone M2)

This document provides exact steps and `adb` commands to test Milestone M2 acceptance criteria on an Android device or emulator.

---

## 1. Grant Notification Listener Access

PaidCheck requires Notification Listener permission to read incoming payment alerts (§7.1, §10.1).

### Via ADB:
```bash
adb shell cmd notification allow_listener com.paidcheck.app/com.paidcheck.app.listener.PaidCheckListenerService
```

### To Verify Listener is Enabled:
```bash
adb shell settings get secure enabled_notification_listeners
```
*(Should include `com.paidcheck.app/com.paidcheck.app.listener.PaidCheckListenerService`)*

### To Revoke Listener Access (for testing degraded states):
```bash
adb shell cmd notification disallow_listener com.paidcheck.app/com.paidcheck.app.listener.PaidCheckListenerService
```

---

## 2. Post Test Notifications via ADB (Invented Formats)

In debug builds, `com.android.shell` is allowlisted and gets the same rules as the wallets; the formats below are invented, so they are read by the generic extractor (amount and name for a wallet with no verified rule) (§16 M2.6b). Use `cmd notification post` to inject synthetic payment notifications.

### 2.1 JazzCash (Incoming Credit — Rs 1,500.00)
```bash
adb shell cmd notification post -S bigtext -t "JazzCash" jc_tag "You have received Rs 1,500.00 from Ahmed Khan (03001234567). TID: JC123456789"
```

### 2.2 Easypaisa (Incoming Credit — Rs 3,200.50)
```bash
adb shell cmd notification post -S bigtext -t "Easypaisa" ep_tag "You have received Rs 3,200.50 from Bilal Hussain (03451234567). Transaction ID: EP9876543210"
```

### 2.3 SadaPay (Incoming Credit — Rs 2,500.00)
```bash
adb shell cmd notification post -S bigtext -t "SadaPay" sp_tag "Received Rs 2,500.00 from Zainab Tariq TID: SP456789123"
```

### 2.4 NayaPay (Incoming Credit — Rs 4,000.00)
```bash
adb shell cmd notification post -S bigtext -t "NayaPay" np_tag "Credited Rs 4,000.00 from Hamza Malik Reference: NP987654"
```

### 2.5 Meezan Bank (Incoming Credit — Rs 7,500.00)
```bash
adb shell cmd notification post -S bigtext -t "Meezan Bank" mz_tag "Credited PKR 7,500.00 from Farhan Qureshi Ref: MZ123987"
```

### 2.6 HBL Mobile (Incoming Credit — Rs 10,000.00)
```bash
adb shell cmd notification post -S bigtext -t "HBL Mobile" hbl_tag "Credited PKR 10,000.00 from Kamran Akmal Reference: HBL554433"
```

---

## 3. Negative / Rejection Tests via ADB

These should be silently dropped by the parser with NO inbox or ledger entries (§7.1, §12.3):

### 3.1 Outgoing Payment (Debit Alert)
```bash
adb shell cmd notification post -S bigtext -t "JazzCash" neg_out "You have sent Rs 2,000.00 to Hassan Raza. TID: OUT123456789"
```

### 3.2 OTP / Security Code
```bash
adb shell cmd notification post -S bigtext -t "Easypaisa" neg_otp "Your OTP code is 9182. Valid for 5 minutes."
```

### 3.3 Balance Inquiry Alert
```bash
adb shell cmd notification post -S bigtext -t "Meezan Bank" neg_bal "Your available balance is PKR 45,200.00"
```

---

## 4. End-to-End Acceptance Tests

### Acceptance (a): Live Ingestion with Listener Access
1. Launch app and grant notification listener access (step 1 above).
2. The health pill on Home screen turns green: **"Listening"**.
3. Open **Notification Simulator** from the Home screen.
4. Tap **"Post System Notification (Live OS Pipeline)"** or run any `adb` command from section 2.
5. Verify: The payment immediately lands in `pc_inbox.db`, is ingested into `ledger_payments`, and displays in the Home screen recent list and full ledger.

### Acceptance (b): Offline / App Killed Ingestion & Idempotency
1. Make sure listener access is granted.
2. Force-stop the PaidCheck app:
   ```bash
   adb shell am force-stop com.paidcheck.app
   ```
3. While the app is dead, post a notification:
   ```bash
   adb shell cmd notification post -S bigtext -t "JazzCash" kill_test "You have received Rs 5,000.00 from Tariq Aziz (03121234567). TID: KILLTEST001"
   ```
   *(Android delivers the notification to `PaidCheckListenerService` which writes parsed fields into `pc_inbox.db`).*
4. Re-open the app:
   ```bash
   adb shell monkey -p com.paidcheck.app -c android.intent.category.LAUNCHER 1
   ```
5. On resume, `InboxIngestor` drains `pc_inbox.db`, inserts the row into `ledger_payments` with `ON CONFLICT(dedupe_key) DO NOTHING`, and acks the inbox row.
6. Verify the entry appears in the ledger **exactly once**.
7. If posted again with the same transaction ID (`KILLTEST001`), verify the dedupe key prevents duplicate ledger rows.

### Acceptance (d): Privacy / No PII in Logcat (§12)
1. Clear logcat buffer:
   ```bash
   adb logcat -c
   ```
2. Start streaming logs filtered for PaidCheck:
   ```bash
   adb logcat | findstr -i "paidcheck"
   ```
   *(or `grep -i paidcheck` on Linux/macOS)*
3. Post 20 test notifications (positive and negative).
4. Verify: Logcat contains **zero** instances of amounts, sender names, account digits, or raw notification bodies.
