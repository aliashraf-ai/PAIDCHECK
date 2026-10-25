/// Inbox ingestor — drains pc_inbox.db into ledger_payments (§7.4).
///
/// Runs on app start, AppLifecycleState.resumed, and each inboxUpdated event.
/// Idempotent: uses ON CONFLICT(dedupe_key) DO NOTHING.
library;

import 'dart:async';

import '../bridge/paidcheck_channel.dart';
import '../core/db/database.dart';
import '../core/models/models.dart';
import '../core/money.dart';
import '../core/names.dart';
import '../core/time.dart';
import 'package:drift/drift.dart';

/// Drains the native inbox and ingests parsed notifications into the ledger.
class InboxIngestor {
  final PaidCheckDatabase _db;
  StreamSubscription<dynamic>? _subscription;

  InboxIngestor(this._db);

  /// Start auto-draining when inboxUpdated events fire (§5, §7.4).
  void startListening({void Function(int count)? onDrained}) {
    _subscription?.cancel();
    _subscription = PaidCheckBridge.inboxUpdates.listen((_) async {
      final count = await drain();
      onDrained?.call(count);
    });
  }

  /// Stop listening to inbox updates.
  void stopListening() {
    _subscription?.cancel();
    _subscription = null;
  }

  /// Drain the native inbox and ingest into the ledger (§7.4).
  ///
  /// Idempotent. Insert with ON CONFLICT DO NOTHING, then ack.
  /// An item is acked only after the ledger insert commits (§5).
  Future<int> drain() async {
    final rows = await PaidCheckBridge.drainInbox();
    if (rows.isEmpty) return 0;

    final ackedIds = <int>[];
    var insertedCount = 0;

    for (final row in rows) {
      final inboxId = (row['id'] as num).toInt();
      final sourcePackage = row['source_package'] as String;
      final networkStr = row['network'] as String;
      final amountRaw = row['amount_raw'] as String;
      final transactionId = row['transaction_id'] as String?;
      final senderName = row['sender_name'] as String?;
      final senderDigits = row['sender_digits'] as String?;
      final receivedAt = (row['received_at'] as num).toInt();

      // Parse amount to paisa
      final amountPaisa = parseAmountToPaisa(amountRaw);
      if (amountPaisa == null || amountPaisa <= 0) {
        // Can't ingest without a valid amount — ack to clear, but don't insert
        ackedIds.add(inboxId);
        continue;
      }

      // Normalise fields (§6.6)
      final normTid = normaliseTid(transactionId);
      final normName = normaliseName(senderName);
      final normDigits = normaliseDigits(senderDigits);

      // Build dedupe key (§6.1)
      final dedupeKey = normTid != null
          ? '$sourcePackage|$normTid'
          : '$sourcePackage|$amountPaisa|${normName ?? ''}|$receivedAt';

      final now = const SystemClock().nowMillis();

      final inserted = await _db.insertLedgerPayment(
        LedgerPaymentsCompanion(
          sourcePackage: Value(sourcePackage),
          network: Value(PaymentNetwork.fromString(networkStr)),
          amountPaisa: Value(amountPaisa),
          transactionId: Value(normTid),
          senderName: Value(normName),
          senderDigits: Value(normDigits),
          receivedAt: Value(receivedAt),
          ingestedAt: Value(now),
          status: const Value(PaymentStatus.unclaimed),
          dedupeKey: Value(dedupeKey),
        ),
      );

      if (inserted) insertedCount++;
      ackedIds.add(inboxId);
    }

    // Ack all processed rows (§5: ack only after ledger insert commits)
    if (ackedIds.isNotEmpty) {
      await PaidCheckBridge.ackInbox(ackedIds);
    }

    return insertedCount;
  }
}
