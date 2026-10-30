/// Debug-only notification simulator (§15.3, §16 M2). The native side only
/// answers these in debug builds; release builds never show the screen.
library;

import 'channel.dart';

abstract interface class NotificationSimulatorPort {
  /// Posts a real Android notification from the app itself, to exercise the
  /// live NotificationListenerService pipeline. False if it could not be posted.
  Future<bool> postSystemNotification({String title = 'PaidCheck', required String text});

  /// Runs a synthetic notification through the native allowlist and parser and,
  /// on a match, into the inbox. The map has `matched` plus the parsed fields,
  /// or a `reason` when it was dropped.
  Future<Map<String, dynamic>> simulate({
    required String package,
    String? title,
    required String text,
    int? timestamp,
  });
}

class ChannelNotificationSimulator implements NotificationSimulatorPort {
  const ChannelNotificationSimulator();

  @override
  Future<bool> postSystemNotification({String title = 'PaidCheck', required String text}) async {
    final result = await bridgeMethods.invokeMethod<bool>('postNotification', {
      'title': title,
      'text': text,
    });
    return result ?? false;
  }

  @override
  Future<Map<String, dynamic>> simulate({
    required String package,
    String? title,
    required String text,
    int? timestamp,
  }) async {
    final result = await bridgeMethods.invokeMethod<Map<dynamic, dynamic>>('simulateNotification', {
      'package': package,
      'title': title,
      'text': text,
      'timestamp': timestamp ?? DateTime.now().millisecondsSinceEpoch,
    });
    if (result == null) return {'matched': false};
    return Map<String, dynamic>.from(result);
  }
}
