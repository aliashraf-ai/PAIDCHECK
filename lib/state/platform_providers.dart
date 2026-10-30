import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../bridge/device_port.dart';
import '../bridge/listener_port.dart';
import '../bridge/simulator_port.dart';
import '../core/allowlist.dart';
import '../core/pin_service.dart';

final pinServiceProvider = Provider<PinService>((ref) => PinService());

/// The Android implementations of the bridge ports. Tests override these.
final listenerAccessProvider = Provider<ListenerAccess>((ref) => const ChannelListenerAccess());
final nativePolicyProvider = Provider<NativePolicy>((ref) => const ChannelNativePolicy());
final deviceInfoProvider = Provider<DeviceInfo>((ref) => const ChannelDevice());
final phoneSettingsProvider = Provider<PhoneSettings>((ref) => const ChannelDevice());
final notificationSimulatorProvider = Provider<NotificationSimulatorPort>(
  (ref) => const ChannelNotificationSimulator(),
);

final walletAppsProvider = FutureProvider<List<WalletApp>>((ref) {
  final device = ref.watch(deviceInfoProvider);
  return loadWalletApps(
    installedPackages: () async {
      return (await device.installedWalletPackages()).map((m) => m['package'] ?? '').toSet();
    },
  );
});

/// The phone maker, for the battery guide. `unknown` if it can't be read.
final manufacturerProvider = FutureProvider<String>((ref) async {
  try {
    return await ref.watch(deviceInfoProvider).manufacturer();
  } catch (_) {
    return 'unknown';
  }
});

/// The app version for the About screen, or empty if it can't be read.
final appVersionProvider = FutureProvider<String>((ref) async {
  try {
    return await ref.watch(deviceInfoProvider).appVersion();
  } catch (_) {
    return '';
  }
});

/// True while battery optimisation still applies to PaidCheck (setup to do).
final batteryOptimisedProvider = FutureProvider.autoDispose<bool>((ref) async {
  try {
    return await ref.watch(phoneSettingsProvider).isBatteryOptimised();
  } catch (_) {
    return true;
  }
});
