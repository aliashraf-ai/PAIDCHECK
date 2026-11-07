import 'install_id.dart';
import 'license_api.dart';
import 'plan_token.dart';
import 'secret_store.dart';
import 'trusted_clock.dart';

enum LicenseStatus { none, active, expired, revoked }

class LicenseState {
  final LicenseStatus status;

  /// Token expiry (UTC ms) while [status] is active or expired.
  final int? expiresAt;

  const LicenseState(this.status, [this.expiresAt]);

  static const none = LicenseState(LicenseStatus.none);

  bool get isPro => status == LicenseStatus.active;
}

enum ActivationResult { activated, invalidKey, revoked, boundElsewhere, rateLimited, offline }

/// Holds the license key and the signed token. Pro is on only while a
/// token verifies offline (signature, this install, not expired); the server
/// is asked again every time the app opens and a revoked key turns Pro off.
class LicenseManager {
  static const _kKey = 'license_key';
  static const _kToken = 'license_token';
  static const _kRevoked = 'license_revoked';

  final SecretStore _store;
  final LicenseApi _api;
  final TokenVerifier _verifier;
  final InstallId _install;
  final TrustedClock _clock;
  Future<void>? _refreshing;

  LicenseManager({
    required this._store,
    required this._api,
    required this._verifier,
    required this._install,
    required this._clock,
  });

  /// Upper-cases, drops anything but letters and digits (up to the 14 a key
  /// has), and puts the dashes back: `pcdwrlzd68t9lg` -> `PC-DWRL-ZD68-T9LG`.
  static String formatKey(String raw) {
    final s = raw.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final c = s.length > 14 ? s.substring(0, 14) : s;
    final parts = <String>[if (c.isNotEmpty) c.substring(0, c.length < 2 ? c.length : 2)];
    for (var i = 2; i < c.length; i += 4) {
      parts.add(c.substring(i, i + 4 > c.length ? c.length : i + 4));
    }
    return parts.join('-');
  }

  static String tidyKey(String raw) {
    final dashed = formatKey(raw);
    return dashed.length == 17 && dashed.startsWith('PC-') ? dashed : raw.trim().toUpperCase();
  }

  Future<PlanToken?> _token({bool allowExpired = false}) async {
    final raw = await _store.read(_kToken);
    if (raw == null) return null;
    final t = await _verifier.verify(
      raw,
      installId: await _install.get(),
      now: _clock.nowMillis(),
      allowExpired: allowExpired,
    );
    if (t != null) _clock.observe(t.iat);
    return t;
  }

  Future<LicenseState> state() async {
    if (await _store.read(_kRevoked) == '1') return const LicenseState(LicenseStatus.revoked);
    final t = await _token(allowExpired: true);
    if (t == null) return LicenseState.none;
    final active = t.exp > _clock.nowMillis();
    return LicenseState(active ? LicenseStatus.active : LicenseStatus.expired, t.exp);
  }

  Future<ActivationResult> activate(String rawKey) async {
    final key = tidyKey(rawKey);
    final reply = await _api.activate(key: key, installId: await _install.get());
    switch (reply.outcome) {
      case LicenseOutcome.ok:
        final stored = await _accept(reply.token, key);
        return stored ? ActivationResult.activated : ActivationResult.offline;
      case LicenseOutcome.invalidKey:
        return ActivationResult.invalidKey;
      case LicenseOutcome.revoked:
        return ActivationResult.revoked;
      case LicenseOutcome.boundElsewhere:
        return ActivationResult.boundElsewhere;
      case LicenseOutcome.rateLimited:
        return ActivationResult.rateLimited;
      case LicenseOutcome.unreachable:
        return ActivationResult.offline;
    }
  }

  /// Asks the server about the saved key. Called every time the app opens or
  /// comes back to the foreground, so a revoked key turns Pro off at the next
  /// open. Offline (or any other failure) it does nothing and the current
  /// 7-day token keeps working until it expires. Never throws. Calls made while
  /// one is already running share it.
  Future<void> refreshOnOpen() => _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  Future<void> _refresh() async {
    try {
      final key = await _store.read(_kKey);
      if (key == null || await _store.read(_kRevoked) == '1') return;

      final reply = await _api.refresh(key: key, installId: await _install.get());
      switch (reply.outcome) {
        case LicenseOutcome.ok:
          await _accept(reply.token, key);
        case LicenseOutcome.revoked:
          await _store.delete(_kToken);
          await _store.write(_kRevoked, '1');
        case LicenseOutcome.invalidKey || LicenseOutcome.boundElsewhere:
          // The key no longer belongs to this phone: Pro off, token kept out.
          await _store.delete(_kToken);
        case LicenseOutcome.rateLimited || LicenseOutcome.unreachable:
          break;
      }
    } catch (_) {
      // Silent by design (PRD 13.6).
    }
  }

  /// Stores [token] only if it verifies for this install.
  Future<bool> _accept(String? token, String key) async {
    if (token == null) return false;
    final t = await _verifier.verify(token, installId: await _install.get(), now: _clock.nowMillis());
    if (t == null) return false;
    await _store.write(_kKey, key);
    await _store.write(_kToken, token);
    await _store.delete(_kRevoked);
    _clock.observe(t.iat);
    return true;
  }
}
