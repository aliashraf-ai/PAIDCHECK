/// Drift table definitions for PaidCheck (§6).
///
/// All timestamps are UTC epoch milliseconds.
/// All money is integer paisa (§6).
library;

import 'package:drift/drift.dart';

/// Payment network enum values (§6.1).
enum PaymentNetwork {
  jazzcash,
  easypaisa,
  sadapay,
  nayapay,
  bankMeezan,
  bankHbl,
  unknown;

  static PaymentNetwork fromString(String val) {
    return switch (val.toLowerCase()) {
      'jazzcash' => PaymentNetwork.jazzcash,
      'easypaisa' => PaymentNetwork.easypaisa,
      'sadapay' => PaymentNetwork.sadapay,
      'nayapay' => PaymentNetwork.nayapay,
      'bank_meezan' => PaymentNetwork.bankMeezan,
      'bank_hbl' => PaymentNetwork.bankHbl,
      _ => PaymentNetwork.unknown,
    };
  }

  String toDbString() {
    return switch (this) {
      PaymentNetwork.jazzcash => 'jazzcash',
      PaymentNetwork.easypaisa => 'easypaisa',
      PaymentNetwork.sadapay => 'sadapay',
      PaymentNetwork.nayapay => 'nayapay',
      PaymentNetwork.bankMeezan => 'bank_meezan',
      PaymentNetwork.bankHbl => 'bank_hbl',
      PaymentNetwork.unknown => 'unknown',
    };
  }
}

/// Payment status enum values (§6.1).
enum PaymentStatus {
  unclaimed,
  claimed,
  fulfilled;

  static PaymentStatus fromString(String val) {
    return switch (val.toLowerCase()) {
      'unclaimed' => PaymentStatus.unclaimed,
      'claimed' => PaymentStatus.claimed,
      'fulfilled' => PaymentStatus.fulfilled,
      _ => PaymentStatus.unclaimed,
    };
  }
}

/// Check status enum values (§6.2).
enum CheckStatus {
  open,
  claimed,
  fulfilled,
  frozen,
  rejected;

  static CheckStatus fromString(String val) {
    return switch (val.toLowerCase()) {
      'open' => CheckStatus.open,
      'claimed' => CheckStatus.claimed,
      'fulfilled' => CheckStatus.fulfilled,
      'frozen' => CheckStatus.frozen,
      'rejected' => CheckStatus.rejected,
      _ => CheckStatus.open,
    };
  }
}

/// Verdict codes (§9.1).
enum VerdictCode {
  verifiedMatch,
  likelyMatch,
  multipleCandidates,
  receiptAlreadyFulfilled,
  conflictAlreadyClaimed,
  predatesLedger,
  noPaymentFound;

  static VerdictCode fromString(String val) {
    return switch (val) {
      'VERIFIED_MATCH' => VerdictCode.verifiedMatch,
      'LIKELY_MATCH' => VerdictCode.likelyMatch,
      'MULTIPLE_CANDIDATES' => VerdictCode.multipleCandidates,
      'RECEIPT_ALREADY_FULFILLED' => VerdictCode.receiptAlreadyFulfilled,
      'CONFLICT_ALREADY_CLAIMED' => VerdictCode.conflictAlreadyClaimed,
      'PREDATES_LEDGER' => VerdictCode.predatesLedger,
      'NO_PAYMENT_FOUND' => VerdictCode.noPaymentFound,
      _ => VerdictCode.noPaymentFound,
    };
  }

  String toDbCode() {
    return switch (this) {
      VerdictCode.verifiedMatch => 'VERIFIED_MATCH',
      VerdictCode.likelyMatch => 'LIKELY_MATCH',
      VerdictCode.multipleCandidates => 'MULTIPLE_CANDIDATES',
      VerdictCode.receiptAlreadyFulfilled => 'RECEIPT_ALREADY_FULFILLED',
      VerdictCode.conflictAlreadyClaimed => 'CONFLICT_ALREADY_CLAIMED',
      VerdictCode.predatesLedger => 'PREDATES_LEDGER',
      VerdictCode.noPaymentFound => 'NO_PAYMENT_FOUND',
    };
  }
}

/// Conflict resolution values (§6.4).
enum ConflictResolution {
  aWins,
  bWins,
  bothRejected;

  static ConflictResolution? fromString(String? val) {
    if (val == null) return null;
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

/// Used receipt source values (§6.3).
enum UsedReceiptSource {
  fulfilled,
  loggedManually;

  static UsedReceiptSource fromString(String val) {
    return switch (val) {
      'fulfilled' => UsedReceiptSource.fulfilled,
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

/// Ledger payments table (§6.1).
///
/// Stores parsed payment data from wallet/bank notifications.
@DataClassName('LedgerPaymentRow')
class LedgerPayments extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get sourcePackage => text()();
  TextColumn get network => textEnum<PaymentNetwork>()();
  IntColumn get amountPaisa => integer()();
  TextColumn get transactionId => text().nullable()();
  TextColumn get senderName => text().nullable()();
  TextColumn get senderDigits => text().nullable()();
  IntColumn get receivedAt => integer()();
  IntColumn get ingestedAt => integer()();
  TextColumn get status => textEnum<PaymentStatus>().withDefault(Constant(PaymentStatus.unclaimed.name))();
  IntColumn get claimedByCheckId => integer().nullable().references(ScreenshotChecks, #id)();
  IntColumn get fulfilledAt => integer().nullable()();
  TextColumn get dedupeKey => text().unique()();
}

/// Screenshot checks table (§6.2).
@DataClassName('ScreenshotCheckRow')
class ScreenshotChecks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get createdAt => integer()();
  TextColumn get imageSha256 => text()();
  TextColumn get receiptNetwork => text().nullable()();
  TextColumn get receiptTid => text().nullable()();
  IntColumn get receiptAmountPaisa => integer().nullable()();
  TextColumn get receiptPayerName => text().nullable()();
  TextColumn get receiptPayerDigits => text().nullable()();
  IntColumn get receiptTime => integer().nullable()();
  BoolColumn get fieldsEdited => boolean().withDefault(const Constant(false))();
  TextColumn get verdict => textEnum<VerdictCode>()();
  TextColumn get verdictReason => text().nullable()();
  IntColumn get matchedPaymentId => integer().nullable().references(LedgerPayments, #id)();
  TextColumn get candidatePaymentIds => text().nullable()();
  TextColumn get status => textEnum<CheckStatus>().withDefault(Constant(CheckStatus.open.name))();
  TextColumn get orderNote => text().nullable()();
  IntColumn get lastEvaluatedAt => integer()();
}

/// Used receipts table (§6.3).
@DataClassName('UsedReceiptRow')
class UsedReceipts extends Table {
  TextColumn get receiptTid => text()();
  IntColumn get checkId => integer().references(ScreenshotChecks, #id)();
  TextColumn get source => textEnum<UsedReceiptSource>()();
  IntColumn get usedAt => integer()();

  @override
  Set<Column> get primaryKey => {receiptTid};
}

/// Conflicts table (§6.4).
@DataClassName('ConflictRow')
class Conflicts extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get paymentId => integer().references(LedgerPayments, #id)();
  @ReferenceName('conflictsAsA')
  IntColumn get checkAId => integer().references(ScreenshotChecks, #id)();
  @ReferenceName('conflictsAsB')
  IntColumn get checkBId => integer().references(ScreenshotChecks, #id)();
  IntColumn get createdAt => integer()();
  IntColumn get resolvedAt => integer().nullable()();
  TextColumn get resolution => textEnum<ConflictResolution>().nullable()();
}

/// Settings table (§6.5, §11) — key/value store.
@DataClassName('SettingRow')
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}
