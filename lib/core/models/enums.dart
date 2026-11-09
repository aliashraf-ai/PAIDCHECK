/// Domain enums shared by every layer (PRD §6, §9.1).
///
/// Pure Dart. The database stores `enum.name` through drift's `textEnum`, so
/// renaming a value is a schema migration — don't.
library;

/// Payment rail / wallet a payment arrived on (§6.1).
enum PaymentNetwork {
  jazzcash('jazzcash'),
  easypaisa('easypaisa'),
  sadapay('sadapay'),
  nayapay('nayapay'),
  bankMeezan('bank_meezan'),
  bankHbl('bank_hbl'),
  unknown('unknown');

  /// Identifier used in rule files and on the wire (`bank_<code>` for banks).
  final String id;

  const PaymentNetwork(this.id);

  /// Maps a rule-file id to a network. Unrecognised ids become [unknown]
  /// rather than throwing: a new rule must never crash ingestion.
  static PaymentNetwork fromString(String val) {
    final v = val.toLowerCase();
    for (final n in values) {
      if (n.id == v) return n;
    }
    return unknown;
  }

  String toDbString() => id;

  /// True when the rail is actually identified. "Same network" checks in the
  /// matcher only apply when both sides are known (§9.3 step B).
  bool get isKnown => this != unknown;
}

/// Ledger payment lifecycle (§6.1). UI: Not linked / Linked / Confirmed.
enum PaymentStatus {
  unclaimed,
  claimed,
  fulfilled;

  static PaymentStatus fromString(String val) {
    return switch (val.toLowerCase()) {
      'claimed' => PaymentStatus.claimed,
      'fulfilled' => PaymentStatus.fulfilled,
      _ => PaymentStatus.unclaimed,
    };
  }
}

/// Screenshot check lifecycle (§6.2). UI: Waiting / Linked / Confirmed /
/// On hold / Rejected.
enum CheckStatus {
  open,
  claimed,
  fulfilled,
  frozen,
  rejected;

  static CheckStatus fromString(String val) {
    return switch (val.toLowerCase()) {
      'claimed' => CheckStatus.claimed,
      'fulfilled' => CheckStatus.fulfilled,
      'frozen' => CheckStatus.frozen,
      'rejected' => CheckStatus.rejected,
      _ => CheckStatus.open,
    };
  }
}

/// The seven verdicts (§9.1). Codes are internal; screens use the UI titles.
enum VerdictCode {
  /// 1 — same-network TID + amount found, unclaimed.
  verifiedMatch('VERIFIED_MATCH'),

  /// 2 — exactly one unclaimed payment matches the composite rule.
  likelyMatch('LIKELY_MATCH'),

  /// 3 — two or more unclaimed payments fit.
  multipleCandidates('MULTIPLE_CANDIDATES'),

  /// 4 — receipt TID or image already used.
  receiptAlreadyFulfilled('RECEIPT_ALREADY_FULFILLED'),

  /// 5 — payment is linked to another open order.
  conflictAlreadyClaimed('CONFLICT_ALREADY_CLAIMED'),

  /// 6 — receipt older than setup or outside the lookback window.
  predatesLedger('PREDATES_LEDGER'),

  /// 7 — no matching notification yet (never "fake").
  noPaymentFound('NO_PAYMENT_FOUND');

  final String code;

  const VerdictCode(this.code);

  /// Unknown codes fall back to the most conservative verdict, never a green.
  static VerdictCode fromString(String val) {
    for (final v in values) {
      if (v.code == val) return v;
    }
    return noPaymentFound;
  }

  String toDbCode() => code;

  /// Verdict number 1–7 as in the PRD table.
  int get number => index + 1;

  /// Only verdict 1 is ever a green "go ahead".
  bool get isGreen => this == verifiedMatch;
}

/// Why a verdict was reached, where the code alone is ambiguous (§6.2).
enum VerdictReason {
  tidUsed('TID_USED'),
  imageReused('IMAGE_REUSED'),
  paymentFulfilled('PAYMENT_FULFILLED'),
  tidAmountMismatch('TID_AMOUNT_MISMATCH'),

  /// Predates Ledger because the receipt time falls in a period when
  /// PaidCheck may not have been listening.
  trackingGap('TRACKING_GAP'),

  /// No payment found by name, but the receipt shows no sender and exactly one unclaimed payment
  /// has its amount within 10 minutes: the owner verifies it by hand. Never green or blue.
  senderNameMissing('SENDER_NAME_MISSING');

  final String code;

  const VerdictReason(this.code);

  static VerdictReason? fromString(String? val) {
    if (val == null) return null;
    for (final r in values) {
      if (r.code == val) return r;
    }
    return null;
  }
}

/// Owner's decision on a two-orders-one-payment conflict (§6.4).
enum ConflictResolution {
  aWins,
  bWins,
  bothRejected;

  static ConflictResolution? fromString(String? val) {
    return switch (val) {
      'a_wins' => ConflictResolution.aWins,
      'b_wins' => ConflictResolution.bWins,
      'both_rejected' => ConflictResolution.bothRejected,
      _ => null,
    };
  }

  String toDbString() {
    return switch (this) {
      ConflictResolution.aWins => 'a_wins',
      ConflictResolution.bWins => 'b_wins',
      ConflictResolution.bothRejected => 'both_rejected',
    };
  }
}

/// How a TID ended up in `used_receipts` (§6.3).
enum UsedReceiptSource {
  fulfilled,
  loggedManually;

  static UsedReceiptSource fromString(String val) {
    return switch (val) {
      'logged_manually' => UsedReceiptSource.loggedManually,
      _ => UsedReceiptSource.fulfilled,
    };
  }

  String toDbString() {
    return switch (this) {
      UsedReceiptSource.fulfilled => 'fulfilled',
      UsedReceiptSource.loggedManually => 'logged_manually',
    };
  }
}
