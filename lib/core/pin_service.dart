/// Owner PIN (PRD 10.2, 12.10): 4-6 digits, salted PBKDF2 hash in secure
/// storage, 5 wrong tries lock entry for 60 s.
library;

import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

enum PinResult { ok, wrong, lockedOut }

class PinService {
  static const maxAttempts = 5;
  static const lockout = Duration(seconds: 60);
  static const minLength = 4;
  static const maxLength = 6;

  static const _kHash = 'owner_pin_hash';
  static const _kSalt = 'owner_pin_salt';
  static const _kLen = 'owner_pin_len';

  final FlutterSecureStorage _storage;
  final Pbkdf2 _kdf = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 100000,
    bits: 256,
  );

  int _failures = 0;
  DateTime? _lockedUntil;

  PinService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  Future<bool> get isSet async => (await _storage.read(key: _kHash)) != null;

  /// Number of digits in the stored PIN (so the keypad knows when to submit).
  Future<int> get length async =>
      int.tryParse(await _storage.read(key: _kLen) ?? '') ?? minLength;

  int get triesLeft => maxAttempts - _failures;

  /// Remaining lockout, or null when entry is allowed.
  Duration? get lockedFor {
    final until = _lockedUntil;
    if (until == null) return null;
    final left = until.difference(DateTime.now());
    if (left.isNegative) {
      _lockedUntil = null;
      _failures = 0;
      return null;
    }
    return left;
  }

  Future<void> setPin(String pin) async {
    assert(RegExp(r'^\d{4,6}$').hasMatch(pin));
    final rng = Random.secure();
    final salt = List<int>.generate(16, (_) => rng.nextInt(256));
    final hash = await _derive(pin, salt);
    await _storage.write(key: _kSalt, value: base64Encode(salt));
    await _storage.write(key: _kHash, value: base64Encode(hash));
    await _storage.write(key: _kLen, value: '${pin.length}');
    _failures = 0;
    _lockedUntil = null;
  }

  Future<PinResult> verify(String pin) async {
    if (lockedFor != null) return PinResult.lockedOut;

    final salt = await _storage.read(key: _kSalt);
    final stored = await _storage.read(key: _kHash);
    if (salt == null || stored == null) return PinResult.wrong;

    final hash = await _derive(pin, base64Decode(salt));
    if (_constantTimeEquals(hash, base64Decode(stored))) {
      _failures = 0;
      return PinResult.ok;
    }

    _failures++;
    if (_failures >= maxAttempts) {
      _lockedUntil = DateTime.now().add(lockout);
      return PinResult.lockedOut;
    }
    return PinResult.wrong;
  }

  Future<void> clear() async {
    await _storage.delete(key: _kHash);
    await _storage.delete(key: _kSalt);
    await _storage.delete(key: _kLen);
    _failures = 0;
    _lockedUntil = null;
  }

  Future<List<int>> _derive(String pin, List<int> salt) async {
    final key = await _kdf.deriveKey(
      secretKey: SecretKey(utf8.encode(pin)),
      nonce: salt,
    );
    return key.extractBytes();
  }

  bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}

