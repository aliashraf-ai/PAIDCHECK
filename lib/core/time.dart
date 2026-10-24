/// Time utilities for PaidCheck.
///
/// All timestamps are UTC epoch milliseconds.
/// Display in device local time (PKT) (§6).
library;

/// Get current time as UTC epoch milliseconds.
int nowUtcMillis() => DateTime.now().toUtc().millisecondsSinceEpoch;

/// Convert epoch milliseconds to DateTime (UTC).
DateTime fromUtcMillis(int millis) =>
    DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);

/// Convert epoch milliseconds to local DateTime for display.
DateTime toLocalDisplay(int millis) =>
    DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true).toLocal();

/// Format a timestamp for display as date + time.
String formatDateTime(int millis) {
  final dt = toLocalDisplay(millis);
  final months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final day = dt.day.toString().padLeft(2, '0');
  final month = months[dt.month - 1];
  final year = dt.year;
  final hour = dt.hour.toString().padLeft(2, '0');
  final minute = dt.minute.toString().padLeft(2, '0');
  return '$day $month $year, $hour:$minute';
}

/// Format a timestamp for display as time only.
String formatTime(int millis) {
  final dt = toLocalDisplay(millis);
  final hour = dt.hour.toString().padLeft(2, '0');
  final minute = dt.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

/// Format a relative time (e.g. "2 min ago", "1 hour ago").
String formatRelative(int millis) {
  final now = DateTime.now().toUtc().millisecondsSinceEpoch;
  final diff = now - millis;

  if (diff < 0) return 'just now';

  final seconds = diff ~/ 1000;
  if (seconds < 60) return 'just now';

  final minutes = seconds ~/ 60;
  if (minutes < 60) return '$minutes min ago';

  final hours = minutes ~/ 60;
  if (hours < 24) return '$hours hour${hours > 1 ? 's' : ''} ago';

  final days = hours ~/ 24;
  if (days < 7) return '$days day${days > 1 ? 's' : ''} ago';

  return formatDateTime(millis);
}

/// Duration constants in milliseconds.
class Durations {
  Durations._();

  static const int oneMinuteMs = 60 * 1000;
  static const int fiveMinutesMs = 5 * oneMinuteMs;
  static const int fifteenMinutesMs = 15 * oneMinuteMs;
  static const int oneHourMs = 60 * oneMinuteMs;
  static const int oneDayMs = 24 * oneHourMs;
  static const int oneWeekMs = 7 * oneDayMs;
}
