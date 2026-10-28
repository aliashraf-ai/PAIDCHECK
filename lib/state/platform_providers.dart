import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../bridge/paidcheck_channel.dart';
import '../core/allowlist.dart';
import '../core/pin_service.dart';

final pinServiceProvider = Provider<PinService>((ref) => PinService());

final walletAppsProvider =
    FutureProvider<List<WalletApp>>((ref) => loadWalletApps());

/// True while battery optimisation still applies to PaidCheck (setup to do).
final batteryOptimisedProvider = FutureProvider.autoDispose<bool>((ref) async {
  try {
    return await PaidCheckBridge.isBatteryOptimised();
  } catch (_) {
    return true;
  }
});
