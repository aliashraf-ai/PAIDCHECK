/// The native inbox as the Dart side sees it (PRD §5.1). An interface so the
/// ingestor can be tested without a platform channel.
library;

import 'dart:async';

import 'channel.dart';

abstract interface class InboxPort {
  /// Parsed notifications waiting in `pc_inbox.db`, oldest first. Each map has
  /// `id`, `source_package`, `network`, `amount_raw`, `transaction_id`,
  /// `sender_name`, `sender_digits`, `received_at`, `rule_id`. Never raw text.
  Future<List<Map<String, dynamic>>> drain();

  /// Tells native to delete these rows. Only call after the ledger insert
  /// has committed (PRD §5).
  Future<void> ack(List<int> ids);

  /// Fires when the listener has added rows.
  Stream<void> get updates;
}

/// [InboxPort] over the `com.paidcheck/bridge` channels.
class ChannelInboxPort implements InboxPort {
  const ChannelInboxPort();

  @override
  Future<List<Map<String, dynamic>>> drain() async {
    final result = await bridgeMethods.invokeMethod<List<dynamic>>('drainInbox');
    if (result == null) return [];
    return result.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
  }

  @override
  Future<void> ack(List<int> ids) async {
    await bridgeMethods.invokeMethod<void>('ackInbox', ids);
  }

  @override
  Stream<void> get updates => inboxEvents.receiveBroadcastStream();
}
