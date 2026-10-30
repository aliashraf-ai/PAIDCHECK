/// Tracking gaps (`tracking_gaps`) and the last time the listener was seen working.
library;

import 'package:drift/drift.dart';

import '../models/models.dart';
import '../tracking.dart';
import 'database.dart';

/// drift implementation of [TrackingGapRepository].
class DriftTrackingGapRepository implements TrackingGapRepository {
  static const _kHealthy = 'listener_healthy_at';

  final PaidCheckDatabase _db;

  DriftTrackingGapRepository(this._db);

  TrackingGap _gap(TrackingGapRow r) => TrackingGap(id: r.id, startAt: r.startAt, endAt: r.endAt);

  @override
  Future<List<TrackingGap>> all() async => meaningfulGaps(
        (await (_db.select(_db.trackingGaps)..orderBy([(t) => OrderingTerm.asc(t.startAt)])).get())
            .map(_gap),
      );

  @override
  Future<TrackingGap?> open() async {
    final r = await (_db.select(_db.trackingGaps)
          ..where((t) => t.endAt.isNull())
          ..limit(1))
        .getSingleOrNull();
    return r == null ? null : _gap(r);
  }

  @override
  Future<void> start(int startAt) => _db.transaction(() async {
        if (await open() != null) return; // one open gap at a time
        await _db.into(_db.trackingGaps).insert(TrackingGapsCompanion.insert(startAt: startAt));
      });

  @override
  Future<void> end(int id, int endAt) =>
      (_db.update(_db.trackingGaps)..where((t) => t.id.equals(id)))
          .write(TrackingGapsCompanion(endAt: Value(endAt)));

  @override
  Future<void> addClosed(int startAt, int endAt) => _db.transaction(() async {
        final same = await (_db.select(_db.trackingGaps)
              ..where((t) => t.startAt.equals(startAt) & t.endAt.equals(endAt))
              ..limit(1))
            .getSingleOrNull();
        if (same != null) return; // concurrent checks must not log the same gap twice
        await _db
            .into(_db.trackingGaps)
            .insert(TrackingGapsCompanion.insert(startAt: startAt, endAt: Value(endAt)));
      });

  @override
  Future<int> lastHealthyAt() async {
    final row = await (_db.select(_db.settings)..where((t) => t.key.equals(_kHealthy))).getSingleOrNull();
    return int.tryParse(row?.value ?? '') ?? 0;
  }

  @override
  Future<void> markHealthy(int at) =>
      _db.into(_db.settings).insertOnConflictUpdate(SettingRow(key: _kHealthy, value: '$at'));
}
