import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../bridge/listener_port.dart';
import '../core/models/models.dart';
import '../core/time.dart';
import '../core/tracking.dart';
import 'data_providers.dart';
import 'ledger_providers.dart';
import 'platform_providers.dart';
import 'settings_providers.dart';

/// Reads the listener's state and can ask Android to restart it.
abstract interface class ListenerProbe {
  Future<ListenerSnapshot> read();

  Future<void> requestRebind();
}

class BridgeListenerProbe implements ListenerProbe {
  final ListenerAccess _listener;

  const BridgeListenerProbe(this._listener);

  @override
  Future<ListenerSnapshot> read() async {
    try {
      final s = await _listener.status();
      int ms(String k) => (s[k] as num?)?.toInt() ?? 0;
      return ListenerSnapshot(
        accessOn: (s['enabled'] as bool?) ?? false,
        connected: (s['connected'] as bool?) ?? false,
        lastConnectedAt: ms('last_connected_at'),
        lastDisconnectedAt: ms('last_disconnected_at'),
        lastPaymentSeenAt: ms('last_payment_seen_at'),
      );
    } catch (_) {
      return const ListenerSnapshot(accessOn: false, connected: false);
    }
  }

  @override
  Future<void> requestRebind() => _listener.requestRebind();
}

/// Checks listener health on start and resume, asks for a rebind when access
/// is on but the service is not bound, and keeps the tracking-gap records.
class TrackingMonitor {
  /// How long a rebind gets before the listener is called down.
  static const rebindWait = Duration(seconds: 2);

  final ListenerProbe _probe;
  final TrackingGapRepository _gaps;
  final Clock _clock;
  final Future<int> Function() _ledgerStartAt;
  final Duration _wait;
  bool _firstCheck = true;

  TrackingMonitor({
    required this._probe,
    required this._gaps,
    required this._clock,
    required this._ledgerStartAt,
    this._wait = rebindWait,
  });

  Future<ListenerSnapshot> check() async {
    var s = await _probe.read();
    if (s.accessOn && !s.connected) {
      await _probe.requestRebind();
      await Future<void>.delayed(_wait);
      s = await _probe.read();
    }
    // The first probe after launch can catch the service before it has bound.
    // Access on but not bound then is not logged as a gap; the next check is,
    // and a real outage still starts at the last proof of life, not at "now".
    final startup = _firstCheck;
    _firstCheck = false;
    try {
      if (!(startup && s.accessOn && !s.connected)) await _record(s);
    } catch (_) {
      // Bookkeeping must never hide the listener's state from the user.
    }
    return s;
  }

  Future<void> _record(ListenerSnapshot s) async {
    final now = _clock.nowMillis();
    final action = planGapUpdate(
      snapshot: s,
      openGap: await _gaps.open(),
      lastHealthyAt: await _gaps.lastHealthyAt(),
      ledgerStartAt: await _ledgerStartAt(),
      now: now,
    );
    switch (action) {
      case OpenGap(:final startAt):
        await _gaps.start(startAt);
      case CloseGap(:final id, :final endAt):
        await _gaps.end(id, endAt);
      case RecordClosedGap(:final startAt, :final endAt):
        await _gaps.addClosed(startAt, endAt);
      case NoGapChange():
        break;
    }
    if (s.working) await _gaps.markHealthy(now);
  }
}

/// Listener health for Home and Settings (PRD §10.2). [enabled] means the
/// listener is working: access is on AND the service is bound.
class ListenerHealth {
  final bool enabled;
  final int lastPaymentSeenAt;

  /// Notification access is on in system settings. When this is true but
  /// [enabled] is not, Android has stopped the service and a rebind failed.
  final bool accessOn;

  const ListenerHealth({
    required this.enabled,
    required this.lastPaymentSeenAt,
    this.accessOn = true,
  });

  static const off = ListenerHealth(enabled: false, lastPaymentSeenAt: 0, accessOn: false);
}

final listenerHealthProvider = FutureProvider.autoDispose<ListenerHealth>((ref) async {
  final s = await ref.watch(trackingMonitorProvider).check();
  return ListenerHealth(
    enabled: s.working,
    accessOn: s.accessOn,
    lastPaymentSeenAt: s.lastPaymentSeenAt,
  );
});

final listenerProbeProvider =
    Provider<ListenerProbe>((ref) => BridgeListenerProbe(ref.watch(listenerAccessProvider)));

final trackingMonitorProvider = Provider<TrackingMonitor>((ref) => TrackingMonitor(
      probe: ref.watch(listenerProbeProvider),
      gaps: ref.watch(trackingGapRepositoryProvider),
      clock: ref.watch(clockProvider),
      ledgerStartAt: () async => (await ref.read(settingsRepositoryProvider).load()).ledgerStartAt,
    ));

/// Enabled wallet apps that posted before but have been quiet for 3+ days.
final silentWalletsProvider = Provider<List<SilentWallet>>((ref) {
  ref.watch(listenerHealthProvider); // re-evaluated on every start/resume check
  final payments = ref.watch(paymentsProvider).value ?? const [];
  final enabled = ref.watch(settingsProvider).value?.enabledPackages ?? const [];
  return silentWallets(
    payments: payments,
    enabledPackages: enabled,
    now: ref.watch(clockProvider).nowMillis(),
  );
});
