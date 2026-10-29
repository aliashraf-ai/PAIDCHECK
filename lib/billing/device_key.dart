/// The phone's key for server-side free checks: a hash of ANDROID_ID made by
/// Kotlin (`sha256("paidcheck-device-v1:" + ANDROID_ID)`), never the raw ID.
abstract interface class DeviceKeyProvider {
  /// Null if the phone gives no ID.
  Future<String?> read();
}
