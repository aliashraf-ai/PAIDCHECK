/// Drift table definitions for PaidCheck (§6).
///
/// All timestamps are UTC epoch milliseconds.
/// All money is integer paisa (§6).
library;

import 'package:drift/drift.dart';

import '../models/enums.dart';

/// Ledger payments table (§6.1).
///
/// Stores parsed payment data from wallet/bank notifications.
@DataClassName('LedgerPaymentRow')
@TableIndex(name: 'idx_ledger_received_at', columns: {#receivedAt})
@TableIndex(name: 'idx_ledger_tid', columns: {#transactionId})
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
@TableIndex(name: 'idx_checks_image_sha', columns: {#imageSha256})
@TableIndex(name: 'idx_checks_status', columns: {#status})
@TableIndex(name: 'idx_checks_created_at', columns: {#createdAt})
class ScreenshotChecks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get createdAt => integer()();

  /// Set when this check was created by editing an earlier one (§8.4).
  IntColumn get parentCheckId => integer().nullable().references(ScreenshotChecks, #id)();

  /// True if it used a free check (false for Pro and for rechecks).
  BoolColumn get counted => boolean().withDefault(const Constant(false))();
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
  BoolColumn get holdDispatch => boolean().withDefault(const Constant(false))();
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

/// Free checks used per week. Deliberately outside "Delete all PaidCheck
/// data" so clearing the app's data does not give new free checks (PRD 13.1).
@DataClassName('FreeUsageRow')
class FreeUsage extends Table {
  /// Monday 00:00 Pakistan time, as UTC epoch milliseconds.
  IntColumn get weekStart => integer()();
  IntColumn get used => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {weekStart};
}

/// Periods when notification tracking was down (or may have been).
@DataClassName('TrackingGapRow')
class TrackingGaps extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get startAt => integer()();

  /// Null while the gap is still open.
  IntColumn get endAt => integer().nullable()();
}
