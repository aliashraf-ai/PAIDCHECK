/// Free checks used per week (`free_usage`).
library;

import '../models/repositories.dart';
import 'database.dart';

/// drift implementation of [FreeUsageRepository].
class DriftFreeUsageRepository implements FreeUsageRepository {
  final PaidCheckDatabase _db;

  DriftFreeUsageRepository(this._db);

  @override
  Future<int> usedIn(int weekStart) async {
    final row = await (_db.select(_db.freeUsage)
          ..where((t) => t.weekStart.equals(weekStart)))
        .getSingleOrNull();
    return row?.used ?? 0;
  }

  @override
  Future<void> increment(int weekStart) => _db.transaction(() async {
        final used = await usedIn(weekStart);
        await _db.into(_db.freeUsage).insertOnConflictUpdate(
              FreeUsageRow(weekStart: weekStart, used: used + 1),
            );
      });

  @override
  Future<void> raiseTo(int weekStart, int used) => _db.transaction(() async {
        if (used > await usedIn(weekStart)) {
          await _db.into(_db.freeUsage).insertOnConflictUpdate(
                FreeUsageRow(weekStart: weekStart, used: used),
              );
        }
      });
}