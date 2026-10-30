/// The notification listener as the Dart side sees it (PRD §7, §10.2): is it
/// working, can it be restarted, and what it is told it may read. Interfaces
/// so tracking and settings logic run without Android.
library;

import 'package:flutter/services.dart';

import 'channel.dart';

/// Reads the listener's state and opens the system page that turns it on.
abstract interface class ListenerAccess {
  /// `enabled` (access on), `connected` (service bound), `last_connected_at`,
  /// `last_disconnected_at`, `last_payment_seen_at` (UTC ms). Missing keys mean
  /// unknown.
  Future<Map<String, dynamic>> status();

  /// Asks Android to bind the listener again (only works while access is on).
  /// True if the request was made.
  Future<bool> requestRebind();

  /// Opens the system notification-access page.
  Future<void> openSettings();
}

/// What the Dart side tells the native listener it may read.
abstract interface class NativePolicy {
  /// Mirrors the consent flag; the listener reads nothing until it is true.
  Future<void> setConsent(bool given);

  /// The wallet/bank packages the owner switched on.
  Future<void> setEnabledPackages(List<String> packages);
}

class ChannelListenerAccess implements ListenerAccess {
  const ChannelListenerAccess();

  @override
  Future<Map<String, dynamic>> status() async {
    final result = await bridgeMethods.invokeMethod<Map<dynamic, dynamic>>('listenerStatus');
    if (result == null) return {'enabled': false};
    return Map<String, dynamic>.from(result);
  }

  @override
  Future<bool> requestRebind() async {
    try {
      return await bridgeMethods.invokeMethod<bool>('requestRebind') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> openSettings() async {
    try {
      await bridgeMethods.invokeMethod<void>('openListenerSettings');
    } on PlatformException {
      // No such settings page on this phone; nothing more to do.
    } on MissingPluginException {
      // Tests and non-Android hosts.
    }
  }
}

class ChannelNativePolicy implements NativePolicy {
  const ChannelNativePolicy();

  @override
  Future<void> setConsent(bool given) async {
    try {
      await bridgeMethods.invokeMethod<void>('setConsent', given);
    } on MissingPluginException {
      // Tests and non-Android hosts have no native gate to update.
    }
  }

  @override
  Future<void> setEnabledPackages(List<String> packages) async {
    try {
      await bridgeMethods.invokeMethod<void>('setEnabledPackages', packages);
    } on MissingPluginException {
      // Tests and non-Android hosts.
    }
  }
}
