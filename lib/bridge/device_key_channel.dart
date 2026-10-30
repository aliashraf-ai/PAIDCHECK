import 'package:flutter/services.dart';

import '../billing/device_key.dart';
import 'channel.dart';

class ChannelDeviceKey implements DeviceKeyProvider {
  const ChannelDeviceKey();

  /// `sha256("paidcheck-device-v1:" + ANDROID_ID)` as hex, or null if the
  /// phone gives no ID. Only this hash is ever sent anywhere (PRD 13.3).
  @override
  Future<String?> read() async {
    try {
      return await bridgeMethods.invokeMethod<String>('deviceKey');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
