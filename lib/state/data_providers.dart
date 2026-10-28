/// Composition root for the data layer: the database, repositories and the
/// native inbox. The only place that constructs them.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../bridge/inbox_port.dart';
import '../core/db/check_repository.dart';
import '../core/db/database.dart';
import '../core/db/free_usage_repository.dart';
import '../core/db/lifecycle_repository.dart';
import '../core/db/tracking_gap_repository.dart';
import '../core/db/transaction_runner.dart';
import '../core/db/receipt_repositories.dart';
import '../core/db/settings_repository.dart';
import '../core/models/models.dart';
import '../core/time.dart';
import '../ledger/inbox_ingestor.dart';
import '../ledger/ledger_repository.dart';

final databaseProvider = Provider<PaidCheckDatabase>((ref) {
  final db = PaidCheckDatabase();
  ref.onDispose(db.close);
  return db;
});

final clockProvider = Provider<Clock>((ref) => const SystemClock());

// Consumers get the interfaces from `core/models/repositories.dart`; only this
// file knows they are backed by drift.
final ledgerRepositoryProvider = Provider<LedgerRepository>(
    (ref) => DriftLedgerRepository(ref.watch(databaseProvider)));

final checkRepositoryProvider = Provider<CheckRepository>(
    (ref) => DriftCheckRepository(ref.watch(databaseProvider)));

final usedReceiptRepositoryProvider = Provider<UsedReceiptRepository>(
    (ref) => DriftUsedReceiptRepository(ref.watch(databaseProvider)));

final conflictRepositoryProvider = Provider<ConflictRepository>(
    (ref) => DriftConflictRepository(ref.watch(databaseProvider)));

final settingsRepositoryProvider = Provider<SettingsRepository>(
    (ref) => DriftSettingsRepository(ref.watch(databaseProvider)));

final transactionRunnerProvider = Provider<TransactionRunner>(
    (ref) => DriftTransactionRunner(ref.watch(databaseProvider)));

final trackingGapRepositoryProvider = Provider<TrackingGapRepository>(
    (ref) => DriftTrackingGapRepository(ref.watch(databaseProvider)));

final freeUsageRepositoryProvider = Provider<FreeUsageRepository>(
    (ref) => DriftFreeUsageRepository(ref.watch(databaseProvider)));

final lifecycleRepositoryProvider = Provider<LifecycleRepository>(
    (ref) => DriftLifecycleRepository(ref.watch(databaseProvider)));

final inboxPortProvider = Provider<InboxPort>((ref) => const ChannelInboxPort());

final inboxIngestorProvider = Provider<InboxIngestor>((ref) {
  final ingestor = InboxIngestor(
    inbox: ref.watch(inboxPortProvider),
    ledger: ref.watch(ledgerRepositoryProvider),
    clock: ref.watch(clockProvider),
  );
  ref.onDispose(ingestor.stopListening);
  return ingestor;
});
