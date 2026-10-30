/// Decisions about listener health, kept pure so they can be tested without
/// Android: when a tracking gap starts and ends, and which wallets went quiet.
library;

import 'models/models.dart';
import 'time.dart';

/// What the native side reports about the notification listener.
class ListenerSnapshot {
  /// Notification access is switched on for PaidCheck in system settings.
  final bool accessOn;

  /// The listener service is currently bound and receiving.
  final bool connected;

  /// UTC ms, 0 = never.
  final int lastConnectedAt;
  final int lastDisconnectedAt;
  final int lastPaymentSeenAt;

  const ListenerSnapshot({
    required this.accessOn,
    required this.connected,
    this.lastConnectedAt = 0,
    this.lastDisconnectedAt = 0,
    this.lastPaymentSeenAt = 0,
  });

  bool get working => accessOn && connected;
}

sealed class GapAction {
  const GapAction();
}

class NoGapChange extends GapAction {
  const NoGapChange();
}

class OpenGap extends GapAction {
  final int startAt;
  const OpenGap(this.startAt);
}

class CloseGap extends GapAction {
  final int id;
  final int endAt;
  const CloseGap(this.id, this.endAt);
}

/// A gap that began and ended while the app was not looking.
class RecordClosedGap extends GapAction {
  final int startAt;
  final int endAt;
  const RecordClosedGap(this.startAt, this.endAt);
}

/// A closed gap shorter than this is a blip (a rebind, a restart), not a
/// period when payments could have been missed.
const minGapMs = Span.minute;

/// The gaps worth acting on: closed ones under [minGapMs] dropped, identical
/// start/end duplicates collapsed. An open gap always stays.
List<TrackingGap> meaningfulGaps(Iterable<TrackingGap> gaps) {
  final seen = <(int, int?)>{};
  return [
    for (final g in gaps)
      if ((g.endAt == null || g.endAt! - g.startAt >= minGapMs) && seen.add((g.startAt, g.endAt))) g,
  ];
}

/// Decides what to do with the gap records, given the listener [snapshot].
///
/// - Not working and no open gap: open one. It starts when the listener
///   reported going down; if it died silently, at the last moment anything
///   proved it was alive (connect, a payment seen, or the app seeing it
///   healthy); if there is no evidence at all, at [ledgerStartAt].
/// - Working again with a gap open: close it when the listener reconnected.
/// - Working, no gap open, but the listener went down and came back since the
///   app last looked: record that stretch.
GapAction planGapUpdate({
  required ListenerSnapshot snapshot,
  required TrackingGap? openGap,
  required int lastHealthyAt,
  required int ledgerStartAt,
  required int now,
}) {
  final s = snapshot;
  if (!s.working) {
    if (openGap != null) return const NoGapChange();
    final reportedDown = s.lastDisconnectedAt > 0 && s.lastDisconnectedAt >= s.lastConnectedAt;
    final alive = [s.lastConnectedAt, s.lastPaymentSeenAt, lastHealthyAt].reduce((a, b) => a > b ? a : b);
    final start = reportedDown ? s.lastDisconnectedAt : (alive > 0 ? alive : ledgerStartAt);
    return start > 0 ? OpenGap(start < now ? start : now) : const NoGapChange();
  }

  if (openGap != null) {
    final end = s.lastConnectedAt > openGap.startAt ? s.lastConnectedAt : now;
    return CloseGap(openGap.id, end);
  }
  final wentDownUnseen = s.lastDisconnectedAt > 0 &&
      s.lastConnectedAt > s.lastDisconnectedAt &&
      s.lastDisconnectedAt > lastHealthyAt;
  return wentDownUnseen && s.lastConnectedAt - s.lastDisconnectedAt >= minGapMs
      ? RecordClosedGap(s.lastDisconnectedAt, s.lastConnectedAt)
      : const NoGapChange();
}

/// A wallet that has posted payments before but nothing for a while.
class SilentWallet {
  final String package;
  final int lastPaymentAt;
  const SilentWallet(this.package, this.lastPaymentAt);
}

const silentWalletAfter = 3 * Span.day;

/// Enabled wallet apps whose newest recorded payment is [after] or more old.
/// A wallet with no payments at all is not reported: nothing says it should
/// have posted.
List<SilentWallet> silentWallets({
  required List<LedgerPayment> payments,
  required List<String> enabledPackages,
  required int now,
  int after = silentWalletAfter,
}) {
  final newest = <String, int>{};
  for (final p in payments) {
    final seen = newest[p.sourcePackage];
    if (seen == null || p.receivedAt > seen) newest[p.sourcePackage] = p.receivedAt;
  }
  return [
    for (final e in newest.entries)
      if (enabledPackages.contains(e.key) && now - e.value >= after) SilentWallet(e.key, e.value),
  ]..sort((a, b) => a.lastPaymentAt.compareTo(b.lastPaymentAt));
}
