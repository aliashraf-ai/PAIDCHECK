import '../core/time.dart';
import 'secret_store.dart';

/// "Now" for licensing and free-check weeks (PRD 13.6): the latest time ever
/// seen, never earlier than the device clock. Moving the phone's clock back
/// therefore never extends a token or reopens a week.
///
/// The high-water mark lives in the secret store. Callers report other
/// trustworthy times (newest ledger payment, newest check, token `iat`) with
/// [observe].
class TrustedClock implements Clock {
  static const _key = 'max_seen_time';
  static const _writeEvery = Span.minute;

  final Clock _device;
  final SecretStore _store;
  int _maxSeen = 0;
  int _persisted = 0;

  TrustedClock(this._device, this._store);

  Future<void> load() async {
    _persisted = _maxSeen = int.tryParse(await _store.read(_key) ?? '') ?? 0;
  }

  /// Records a time seen elsewhere. Only ever moves forward.
  void observe(int millis) {
    if (millis > _maxSeen) _maxSeen = millis;
  }

  @override
  int nowMillis() {
    observe(_device.nowMillis());
    if (_maxSeen - _persisted >= _writeEvery) {
      _persisted = _maxSeen;
      _store.write(_key, '$_maxSeen'); // best effort
    }
    return _maxSeen;
  }
}
