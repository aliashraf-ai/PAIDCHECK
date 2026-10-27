import '../core/models/repositories.dart';
import '../core/time.dart';
import 'license_manager.dart';
import 'trusted_clock.dart';

/// What the UI shows about the plan.
class PlanInfo {
  final bool isPro;
  final int freeChecksLeft;
  final int freeChecksTotal;
  final LicenseStatus license;

  /// When the current Pro token runs out (UTC ms), if there is one.
  final int? proExpiresAt;

  const PlanInfo({
    required this.isPro,
    required this.freeChecksLeft,
    this.freeChecksTotal = PlanGate.freeChecksPerWeek,
    this.license = LicenseStatus.none,
    this.proExpiresAt,
  });
}

/// Monday 00:00 Pakistan time (UTC+5) at or before [millis], as UTC ms.
int weekStartOf(int millis) {
  const offset = 5 * Span.hour;
  final days = (millis + offset) ~/ Span.day;
  final sinceMonday = (days + 3) % 7; // 1970-01-01 was a Thursday
  return (days - sinceMonday) * Span.day - offset;
}

/// The two questions the rest of the app asks (PRD 13.6). Call
/// [canStartCheck] before OCR runs, from every entry point.
class PlanGate {
  static const freeChecksPerWeek = 5;

  final LicenseManager _license;
  final FreeUsageRepository _usage;
  final TrustedClock _clock;

  PlanGate({
    required this._license,
    required this._usage,
    required this._clock,
  });

  Future<PlanInfo> info() async {
    final lic = await _license.state();
    final used = await _usage.usedIn(weekStartOf(_clock.nowMillis()));
    return PlanInfo(
      isPro: lic.isPro,
      freeChecksLeft: (freeChecksPerWeek - used).clamp(0, freeChecksPerWeek),
      license: lic.status,
      proExpiresAt: lic.expiresAt,
    );
  }

  Future<bool> canStartCheck() async {
    final p = await info();
    return p.isPro || p.freeChecksLeft > 0;
  }

  Future<bool> canViewPayments() async => (await _license.state()).isPro;

  /// Call when a check is stored as counted (PRD 8.4). Pro does not count.
  Future<void> recordCountedCheck() async {
    if ((await _license.state()).isPro) return;
    await _usage.increment(weekStartOf(_clock.nowMillis()));
  }
}
