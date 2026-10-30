/// What the phone tells the app about itself (PRD §7.2, §10.2): which make it
/// is, which supported wallets are installed, and the system pages the owner
/// must visit to keep PaidCheck running. Interfaces so onboarding and settings
/// run without Android.
library;

import 'package:flutter/services.dart';

import 'channel.dart';

abstract interface class DeviceInfo {
  /// The phone maker as Android reports it, or `unknown`.
  Future<String> manufacturer();

  /// The installed app's version, like `1.0.0 (1)`. Empty if it can't be read.
  Future<String> appVersion();

  /// Allowlisted wallet/bank apps installed here: maps with `package`,
  /// `network` and `name`.
  Future<List<Map<String, String>>> installedWalletPackages();
}

/// The system pages that keep the listener alive.
abstract interface class PhoneSettings {
  /// True while battery optimisation still applies to PaidCheck.
  Future<bool> isBatteryOptimised();

  /// Opens the battery-optimisation settings.
  Future<void> openBatterySettings();

  /// Opens PaidCheck's App info page, where Android 13+ hides
  /// "Allow restricted settings" for apps installed outside the Play Store.
  Future<void> openAppInfo();
}

class ChannelDevice implements DeviceInfo, PhoneSettings {
  const ChannelDevice();

  @override
  Future<String> manufacturer() async {
    try {
      return await bridgeMethods.invokeMethod<String>('getManufacturer') ?? 'unknown';
    } on MissingPluginException {
      return 'unknown';
    }
  }

  @override
  Future<String> appVersion() async {
    try {
      return await bridgeMethods.invokeMethod<String>('appVersion') ?? '';
    } on MissingPluginException {
      return '';
    }
  }

  @override
  Future<List<Map<String, String>>> installedWalletPackages() async {
    final result = await bridgeMethods.invokeMethod<List<dynamic>>('installedPackages');
    if (result == null) return [];
    return result.whereType<Map>().map((m) => Map<String, String>.from(m)).toList();
  }

  @override
  Future<bool> isBatteryOptimised() async =>
      await bridgeMethods.invokeMethod<bool>('isBatteryOptimised') ?? true;

  @override
  Future<void> openBatterySettings() => _open('openBatterySettings');

  @override
  Future<void> openAppInfo() => _open('openAppInfo');

  Future<void> _open(String method) async {
    try {
      await bridgeMethods.invokeMethod<void>(method);
    } on PlatformException {
      // No such page on this phone; the on-screen steps still apply.
    } on MissingPluginException {
      // Tests and non-Android hosts.
    }
  }
}
