import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../bridge/paidcheck_channel.dart';
import '../core/allowlist.dart';
import '../core/pin_service.dart';

final pinServiceProvider = Provider<PinService>((ref) => PinService());

final walletAppsProvider =
    FutureProvider<List<WalletApp>>((ref) => loadWalletApps());

/// Listener health for the Home pill (PRD §10.2).
class ListenerHealth {
  final bool enabled;
  final int lastPaymentSeenAt;

  const ListenerHealth({required this.enabled, required this.lastPaymentSeenAt});

  static const off = ListenerHealth(enabled: false, lastPaymentSeenAt: 0);
}

final listenerHealthProvider =
    FutureProvider.autoDispose<ListenerHealth>((ref) async {
  try {
    final s = await PaidCheckBridge.listenerStatus();
    return ListenerHealth(
      enabled: (s['enabled'] as bool?) ?? false,
      lastPaymentSeenAt: (s['last_payment_seen_at'] as num?)?.toInt() ?? 0,
    );
  } catch (_) {
    return ListenerHealth.off;
  }
});

/// True while battery optimisation still applies to PaidCheck (setup to do).
final batteryOptimisedProvider = FutureProvider.autoDispose<bool>((ref) async {
  try {
    return await PaidCheckBridge.isBatteryOptimised();
  } catch (_) {
    return true;
  }
});
