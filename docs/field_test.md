# PaidCheck — Field Test Notes

Answers to the §17 open questions, from real notifications and receipts on one phone: a TECNO CH6h
(Android 12), 28–29 October 2026. Only what was seen is written down; "not tested" means exactly that.
Names, numbers and TIDs are left out on purpose.

## Notification Test Results

### Q1: Fields in receiver's incoming notification
| App | Amount | TID | Full sender name | Digits |
|---|---|---|---|---|
| JazzCash (Raast credit, title "Raast Incoming Payment") | Yes: `Rs 10.0` | Yes: 12 digits, after `TID:` | Yes, in capitals | Yes: the sender's account, masked (`AC ***************101226857`); the text also holds the owner's own number, which is never taken |
| NayaPay (two templates: "Rs. N received from NAME." and "NAME sent you Rs. N.") | Yes: `Rs. 3` | **No TID** | Yes | No |
| Easypaisa | not tested | not tested | not tested | not tested |
| SadaPay | not tested | not tested | not tested | not tested |
| Meezan Bank | not tested | not tested | not tested | not tested |
| HBL | not tested | not tested | not tested | not tested |

NayaPay sends the same event in other wordings too ("You've got money", "Money sent" for an outgoing payment).
The reader handles both credit templates and ignores outgoing ones.

### Q2: Does sender's receipt TID equal receiver's notification TID?
**No**, for a NayaPay receipt of a Raast transfer to a JazzCash account. The receipt carries NayaPay's own
Raast ID (starts `6AE2…`, 24 characters); the JazzCash notification carries a different 12-digit TID.
So this pair can never be a Verified match by TID. It can only be matched by amount, exact sender name and
time (Likely), or checked by hand (see D16). Same-network receipts (NayaPay to NayaPay) have no notification
TID to compare.

### Q3: Does buyer's receipt show payer name?
**Sometimes.** The NayaPay Raast receipt prints it as `Source Acc. Title`. On one receipt the name was not
read at all (the sender is under "Additional Information", which has to be expanded before the screenshot).
That case is now the orange "Sender not shown" state, with a message to ask the buyer to expand it and resend.
Other apps' receipts: not tested.

### Q4: Is sender name ever truncated or masked?
Not in the notifications seen: JazzCash prints the full name in capitals, NayaPay the full name. The sender's
account number is masked (asterisks, last digits shown). Receipts: no truncation seen. Other apps: not tested.

### Q5: With "hide sensitive content" on, does listener receive full text?
Not tested.

### Q6: Listener survival on battery management (Xiaomi/Oppo/Samsung)?
Not tested on those phones. On the TECNO, with notification access on and battery settings left at their
defaults, JazzCash and NayaPay notifications were recorded over about two and a half hours, and no tracking
gap was logged. That is not a long-run test. The onboarding battery page names Tecno and Infinix.

### Q7: Does wallet notification arrive when wallet app is killed?
Not tested.

### Q8: Exact package IDs
| App | Package ID | Confirmed |
|---|---|---|
| JazzCash | com.techlogix.mobilinkcustomer | ✅ real notifications recorded from it |
| Easypaisa | com.easypaisa.easypaisa | ❌ not tested |
| SadaPay | com.sadapay.app | ❌ not tested |
| NayaPay | com.nayapay.app | ✅ real notifications recorded from it |
| Meezan Bank | com.meezan.mbl | ❌ not tested |
| HBL | com.hbl.android | ❌ not tested |

## What the field test changed
- JazzCash and NayaPay credits have verified rules; every other wallet is read by the generic reader as amount
  and name only (never a TID, never Verified). See D12 and D14.
- A receipt that does not show the sender's name now gets a manual check when exactly one payment of that
  amount arrived within 10 minutes (D16).
- A screenshot of a wallet notification is not checked (D13).
- Before a public release the remaining four wallets still need real samples.
