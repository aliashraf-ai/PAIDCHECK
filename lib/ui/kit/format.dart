/// Display formatting for the UI. Ledger maths stays in `core/money.dart`.
library;

import '../../core/money.dart';
import '../../core/time.dart';

int _systemNow() => const SystemClock().nowMillis();

/// Epoch millis → local DateTime for display (§6: stored UTC, shown local).
DateTime toLocalDisplay(int millis) => fromUtcMillis(millis).toLocal();

/// 12 Oct 2026, 18:15.
String formatDateTime(int millis) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final dt = toLocalDisplay(millis);
  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  return '${dt.day} ${months[dt.month - 1]} ${dt.year}, $hh:$mm';
}

/// 3 min ago, 2 hours ago; older than a week falls back to a date.
String formatRelative(int millis, {int? now}) {
  final diff = (now ?? _systemNow()) - millis;
  if (diff < Span.minute) return 'just now';
  if (diff < Span.hour) return '${diff ~/ Span.minute} min ago';
  if (diff < Span.day) {
    final h = diff ~/ Span.hour;
    return '$h hour${h > 1 ? 's' : ''} ago';
  }
  if (diff < Span.week) {
    final d = diff ~/ Span.day;
    return '$d day${d > 1 ? 's' : ''} ago';
  }
  return formatDateTime(millis);
}

/// 250000 → "Rs 2,500", 250050 → "Rs 2,500.50". The `.00` is noise on a
/// verdict, so it is dropped when there are no paisa.
String formatRs(int paisa) {
  final full = formatPaisa(paisa);
  return full.endsWith('.00') ? full.substring(0, full.length - 3) : full;
}

/// 3850000 → "Rs 38.5k". Used only where space is tight (stat tiles).
String formatRsCompact(int paisa) {
  final rupees = paisa / 100;
  if (rupees >= 100000) {
    return 'Rs ${_trim(rupees / 100000)}L';
  }
  if (rupees >= 10000) {
    return 'Rs ${_trim(rupees / 1000)}k';
  }
  return formatRs(paisa);
}

String _trim(double v) {
  final s = v.toStringAsFixed(1);
  return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
}

/// 3:41 PM
String formatClock(int millis) {
  final dt = toLocalDisplay(millis);
  final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final m = dt.minute.toString().padLeft(2, '0');
  return '$h:$m ${dt.hour >= 12 ? 'PM' : 'AM'}';
}

/// "Today, 3:41 PM" / "Yesterday, 7:14 PM" / "12 Oct, 6:15 PM".
String formatDayClock(int millis, {int? nowMillis}) {
  final dt = toLocalDisplay(millis);
  final now = toLocalDisplay(nowMillis ?? _systemNow());
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(dt.year, dt.month, dt.day);
  final diff = today.difference(day).inDays;
  final clock = formatClock(millis);
  if (diff == 0) return 'Today, $clock';
  if (diff == 1) return 'Yesterday, $clock';
  return '${formatShortDate(millis)}, $clock';
}

/// 12 Oct
String formatShortDate(int millis) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final dt = toLocalDisplay(millis);
  return '${dt.day} ${months[dt.month - 1]}';
}

/// "Today" / "Yesterday" / "12 Oct" — list section headings.
String dayLabel(int millis, {int? nowMillis}) {
  final dt = toLocalDisplay(millis);
  final now = toLocalDisplay(nowMillis ?? _systemNow());
  final diff = DateTime(now.year, now.month, now.day)
      .difference(DateTime(dt.year, dt.month, dt.day))
      .inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  return formatShortDate(millis);
}

/// "3 min ago" style, trimmed for the listener pill.
String agoShort(int millis) => formatRelative(millis);

/// Names are stored case-folded (§6.7); show them title-cased.
String displayName(String? stored, {String fallback = 'Unknown sender'}) {
  final s = stored?.trim() ?? '';
  if (s.isEmpty) return fallback;
  return s
      .split(RegExp(r'\s+'))
      .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
      .join(' ');
}

/// Wallet label for a payment network (§6.1).
String networkLabel(String dbNetwork) => switch (dbNetwork) {
      'jazzcash' => 'JazzCash',
      'easypaisa' => 'Easypaisa',
      'sadapay' => 'SadaPay',
      'nayapay' => 'NayaPay',
      'bank_meezan' => 'Meezan Bank',
      'bank_hbl' => 'HBL',
      _ => 'Bank transfer',
    };
