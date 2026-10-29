/// Dart-side bridge to native Android (Kotlin) via MethodChannel/EventChannel (§5).
library;

import 'dart:async';

import 'package:flutter/services.dart';

/// Bridge to the native PaidCheck Android module.
///
/// MethodChannel for request/response calls.
/// EventChannel for real-time inbox update notifications.
class PaidCheckBridge {
  static const _methodChannel = MethodChannel('com.paidcheck/bridge');
  static const _eventChannel = EventChannel('com.paidcheck/inbox_events');

  /// Stream of inbox update events from the native listener.
  /// Fires when a new payment notification is parsed and inserted into pc_inbox.db.
  static Stream<dynamic> get inboxUpdates =>
      _eventChannel.receiveBroadcastStream();

  /// Ping the native bridge — for M1 acceptance test.
  static Future<String> ping() async {
    final result = await _methodChannel.invokeMethod<String>('ping');
    return result ?? 'no response';
  }

  /// Drain all rows from pc_inbox.db (§7.4).
  /// Returns a list of maps with parsed notification fields.
  static Future<List<Map<String, dynamic>>> drainInbox() async {
    final result = await _methodChannel.invokeMethod<List<dynamic>>('drainInbox');
    if (result == null) return [];
    return result
        .whereType<Map>()
        .map((m) => Map<String, dynamic>.from(m))
        .toList();
  }

  /// Acknowledge (delete) inbox rows after ledger insert (§5).
  static Future<void> ackInbox(List<int> ids) async {
    await _methodChannel.invokeMethod<void>('ackInbox', ids);
  }

  /// Check if the notification listener service is enabled.
  /// Returns a map with 'enabled' (access on), 'connected' (service bound),
  /// 'last_connected_at', 'last_disconnected_at', 'last_payment_seen_at'.
  static Future<Map<String, dynamic>> listenerStatus() async {
    final result =
        await _methodChannel.invokeMethod<Map<dynamic, dynamic>>('listenerStatus');
    if (result == null) return {'enabled': false};
    return Map<String, dynamic>.from(result);
  }

  /// `sha256("paidcheck-device-v1:" + ANDROID_ID)` as hex, or null if the
  /// phone gives no ID. Only this hash is ever sent anywhere (PRD 13.3).
  static Future<String?> deviceKey() async {
    try {
      return await _methodChannel.invokeMethod<String>('deviceKey');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Ask Android to bind the listener again (only works while access is on).
  /// True if the request was made.
  static Future<bool> requestRebind() async {
    try {
      return await _methodChannel.invokeMethod<bool>('requestRebind') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Mirror the consent flag to native storage (PRD 5.1, 7.1). Until the
  /// Kotlin handler exists this is a no-op rather than an error.
  static Future<void> setConsent(bool given) async {
    try {
      await _methodChannel.invokeMethod<void>('setConsent', given);
    } on MissingPluginException {
      // TODO(M2): native consent gate not implemented yet.
    }
  }

  /// Open the system notification listener settings page (§10.1).
  static Future<void> openListenerSettings() async {
    await _methodChannel.invokeMethod<void>('openListenerSettings');
  }

  /// Open the battery optimisation settings page (§10.1).
  static Future<void> openBatterySettings() async {
    await _methodChannel.invokeMethod<void>('openBatterySettings');
  }

  /// Check if the app is battery-optimised (true = bad, needs fixing).
  static Future<bool> isBatteryOptimised() async {
    final result =
        await _methodChannel.invokeMethod<bool>('isBatteryOptimised');
    return result ?? true;
  }

  /// Get list of allowlisted packages that are installed on the device (§7.2).
  static Future<List<Map<String, String>>> installedPackages() async {
    final result =
        await _methodChannel.invokeMethod<List<dynamic>>('installedPackages');
    if (result == null) return [];
    return result
        .whereType<Map>()
        .map((m) => Map<String, String>.from(m))
        .toList();
  }

  /// Update the set of enabled packages in native SharedPreferences (§11).
  static Future<void> setEnabledPackages(List<String> packages) async {
    await _methodChannel.invokeMethod<void>('setEnabledPackages', packages);
  }

  /// Get device manufacturer for OEM-specific battery guide (§10.1).
  static Future<String> getManufacturer() async {
    final result =
        await _methodChannel.invokeMethod<String>('getManufacturer');
    return result ?? 'unknown';
  }

  /// Post a real Android system notification from the app itself (Debug only, §16 M2.6a).
  ///
  /// Exercises the real NotificationListenerService pipeline on a physical device or emulator.
  static Future<bool> postNotification({
    String title = 'PaidCheck',
    required String text,
  }) async {
    final result = await _methodChannel.invokeMethod<bool>('postNotification', {
      'title': title,
      'text': text,
    });
    return result ?? false;
  }

  /// Simulate an incoming notification for testing (§15.3, §16 M2).
  ///
  /// Passes the notification through the native allowlist/deny check and
  /// NotificationParser. If it matches, inserts it into pc_inbox.db and triggers
  /// the inboxUpdated event.
  static Future<Map<String, dynamic>> simulateNotification({
    required String package,
    String? title,
    required String text,
    int? timestamp,
  }) async {
    final result = await _methodChannel.invokeMethod<Map<dynamic, dynamic>>(
      'simulateNotification',
      {
        'package': package,
        'title': title,
        'text': text,
        'timestamp': timestamp ?? DateTime.now().millisecondsSinceEpoch,
      },
    );
    if (result == null) return {'matched': false};
    return Map<String, dynamic>.from(result);
  }
}
