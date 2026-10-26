/// Inbox ingestor: drains `pc_inbox.db` into `ledger_payments` (PRD §7.4).
///
/// Runs on app start, on resume and on each `inboxUpdated` event. Idempotent:
/// duplicates are skipped by dedupe key. A row is acknowledged (deleted
/// natively) only after its ledger insert has committed (PRD §5), so a
/// failure can never lose a payment.
library;

import 'dart:async';

import '../bridge/inbox_port.dart';
import '../core/models/models.dart';
import '../core/time.dart';

class InboxIngestor {
  final InboxPort _inbox;
  final LedgerRepository _ledger;
  final Clock _clock;

  StreamSubscription<void>? _subscription;
  Future<int>? _inFlight;

  InboxIngestor({
    required this._inbox,
    required this._ledger,
    this._clock = const SystemClock(),
  });

  /// Drain whenever the listener reports new rows (PRD §5, §7.4).
  void startListening({void Function(int count)? onDrained}) {
    _subscription?.cancel();
    _subscription = _inbox.updates.listen((_) async {
      final count = await drain();
      onDrained?.call(count);
    });
  }

  void stopListening() {
    _subscription?.cancel();
    _subscription = null;
  }

  /// Moves everything in the native inbox into the ledger and returns how
  /// many payments were new. Overlapping calls share one run.
  Future<int> drain() =>
      _inFlight ??= _drain().whenComplete(() => _inFlight = null);

  Future<int> _drain() async {
    final rows = await _inbox.drain();
    if (rows.isEmpty) return 0;

    final done = <int>[];
    var inserted = 0;
    try {
      for (final row in rows) {
        final id = _intOf(row['id']);
        if (id == null) continue; // cannot be acknowledged without an id

        final draft = _draftOf(row);
        // A row that cannot become a payment (bad amount, malformed) is
        // dropped: nothing is stored for it (PRD §5).
        if (draft != null && await _ledger.insertIfNew(draft)) inserted++;
        done.add(id);
      }
    } finally {
      // Whatever committed is acknowledged, even if a later row failed.
      if (done.isNotEmpty) await _inbox.ack(done);
    }
    return inserted;
  }

  PaymentDraft? _draftOf(Map<String, dynamic> row) {
    try {
      return PaymentDraft.fromNotification(
        sourcePackage: row['source_package'] as String,
        network: row['network'] as String,
        amountRaw: row['amount_raw'] as String,
        transactionId: row['transaction_id'] as String?,
        senderName: row['sender_name'] as String?,
        senderDigits: row['sender_digits'] as String?,
        receivedAt: _intOf(row['received_at'])!,
        now: _clock.nowMillis(),
      );
    } catch (_) {
      return null;
    }
  }

  static int? _intOf(Object? v) => v is num ? v.toInt() : null;
}
