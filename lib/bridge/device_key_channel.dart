import '../bridge/paidcheck_channel.dart';
import '../billing/device_key.dart';

class ChannelDeviceKey implements DeviceKeyProvider {
  const ChannelDeviceKey();

  @override
  Future<String?> read() => PaidCheckBridge.deviceKey();
}
