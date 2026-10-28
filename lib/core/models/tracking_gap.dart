/// A stretch of time when PaidCheck may not have been receiving payment
/// notifications (access turned off, listener killed). Receipts from inside
/// a gap cannot be called "No payment found": the payment may simply have
/// been missed.
class TrackingGap {
  final int id;

  /// UTC epoch ms.
  final int startAt;

  /// Null while the gap is still open (tracking has not resumed).
  final int? endAt;

  const TrackingGap({required this.id, required this.startAt, this.endAt});

  bool get isOpen => endAt == null;

  /// True if the gap overlaps `[from, to]` (both ends inclusive). An open gap
  /// runs to the end of time.
  bool overlaps(int from, int to) => startAt <= to && (endAt == null || endAt! >= from);

  @override
  String toString() => 'TrackingGap($id, $startAt..${endAt ?? 'open'})';
}
