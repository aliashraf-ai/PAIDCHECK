/// Time primitives for PaidCheck.
///
/// All timestamps are UTC epoch milliseconds (PRD §6). Display formatting
/// lives in the UI (`ui/kit/format.dart`); this file only has what the
/// domain needs.
library;

/// Source of "now". Domain and application code take a [Clock] (or an `int
/// now`) instead of reading the system clock, so behaviour is testable and
/// the matcher stays pure (§9.2).
abstract interface class Clock {
  /// Current time, UTC epoch milliseconds.
  int nowMillis();
}

/// The device clock.
class SystemClock implements Clock {
  const SystemClock();

  @override
  int nowMillis() => DateTime.now().toUtc().millisecondsSinceEpoch;
}

/// A clock you set by hand, for tests.
class FixedClock implements Clock {
  int now;

  FixedClock(this.now);

  @override
  int nowMillis() => now;
}

/// Convert epoch milliseconds to a UTC [DateTime].
DateTime fromUtcMillis(int millis) =>
    DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);

/// Common spans in milliseconds.
class Span {
  Span._();

  static const int minute = 60 * 1000;
  static const int hour = 60 * minute;
  static const int day = 24 * hour;
  static const int week = 7 * day;
}
