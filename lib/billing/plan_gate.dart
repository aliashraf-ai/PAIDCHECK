import '../core/models/repositories.dart';
import '../core/time.dart';
import 'device_key.dart';
import 'install_id.dart';
import 'license_api.dart';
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

enum GateDenied {
  /// The five free checks of this week are used.
  limitReached,

  /// Free checks are counted on the server, so the phone must be online.
  /// "Connect to the internet to use free checks."
  offline,
}

class GateDecision {
  final GateDenied? denied;

  const GateDecision.allowed() : denied = null;
  const GateDecision.denied(GateDenied this.denied);

  bool get allowed => denied == null;
}

/// The gate in front of every new check (PRD 13.6). Pro works offline.
/// A free check is used on the server before OCR runs: five per phone per
/// Pakistan week, counted there, so reinstalling or clearing data gives
/// nothing back. The count kept in `free_usage` is only a mirror for display.
class PlanGate {
  static const freeChecksPerWeek = 5;
  static const offlineMessage = 'Connect to the internet to use free checks.';

  final LicenseManager _license;
  final FreeUsageRepository _usage;
  final TrustedClock _clock;
  final FreeCheckApi _api;
  final DeviceKeyProvider _device;
  final InstallId _install;

  PlanGate({
    required this._license,
    required this._usage,
    required this._clock,
    required this._api,
    required this._device,
    required this._install,
  });

  /// Plan facts for the screens. Free checks left come from the last answer
  /// the server gave this week.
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

  /// Asked before any new check starts: share, gallery, and editing a verdict
  /// (which is a new check). Pro is allowed with no network. A free check is
  /// used up on the server first; no answer means no check.
  Future<GateDecision> authorizeNewCheck() async {
    if ((await _license.state()).isPro) return const GateDecision.allowed();

    final device = await _device.read();
    if (device == null) return const GateDecision.denied(GateDenied.offline);
    final reply = await _api.useFreeCheck(deviceKey: device, installId: await _install.get());

    switch (reply.outcome) {
      case FreeOutcome.ok:
        await _mirror(reply.used);
        return const GateDecision.allowed();
      case FreeOutcome.limitReached:
        await _mirror(freeChecksPerWeek);
        return const GateDecision.denied(GateDenied.limitReached);
      case FreeOutcome.unreachable:
        return const GateDecision.denied(GateDenied.offline);
    }
  }

  Future<bool> canViewPayments() async => (await _license.state()).isPro;

  Future<void> _mirror(int used) => _usage.raiseTo(weekStartOf(_clock.nowMillis()), used);
}
