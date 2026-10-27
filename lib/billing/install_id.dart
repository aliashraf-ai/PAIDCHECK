import 'dart:math';

import 'secret_store.dart';

/// Random 128-bit install ID, created on first use and kept in secure
/// storage. Clearing app data creates a new one (PRD 13.3).
class InstallId {
  static const _key = 'install_id';

  final SecretStore _store;
  final Random _random;
  String? _cached;

  InstallId(this._store, {Random? random}) : _random = random ?? Random.secure();

  Future<String> get() async {
    final cached = _cached;
    if (cached != null) return cached;
    var id = await _store.read(_key);
    if (id == null || id.length != 32) {
      id = List.generate(16, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
      await _store.write(_key, id);
    }
    return _cached = id;
  }
}
