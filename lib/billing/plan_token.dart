import 'dart:convert';

import 'package:cryptography/cryptography.dart';

/// A verified license token (payload only; the signature has been checked).
class PlanToken {
  final String kid;
  final String type;
  final String install;
  final int iat;
  final int exp;

  const PlanToken({
    required this.kid,
    required this.type,
    required this.install,
    required this.iat,
    required this.exp,
  });

  @override
  String toString() => 'PlanToken(type: $type, exp: $exp)';
}

/// Offline Ed25519 verification of `base64url(payload).base64url(signature)`.
/// Any failure gives null: no exception, no dialog (PRD 13.6).
class TokenVerifier {
  final Map<String, List<int>> _publicKeys;
  final String packageName;
  final Ed25519 _ed = Ed25519();

  /// [publicKeys] maps `kid` to the 32-byte public key.
  TokenVerifier({required this._publicKeys, required this.packageName});

  /// Joins the split public keys from `license_config.dart`.
  factory TokenVerifier.fromParts(Map<String, List<String>> parts, {required String packageName}) {
    final keys = <String, List<int>>{};
    parts.forEach((kid, pieces) {
      try {
        final bytes = base64.decode(pieces.join());
        if (bytes.length == 32) keys[kid] = bytes;
      } catch (_) {
        // A placeholder or damaged entry simply never verifies.
      }
    });
    return TokenVerifier(publicKeys: keys, packageName: packageName);
  }

  /// The token if the signature, package, install and type check out and it
  /// has not expired at [now]. With [allowExpired] an otherwise valid but
  /// expired token is returned too, so the UI can say "expired".
  Future<PlanToken?> verify(
    String token, {
    required String installId,
    required int now,
    String type = 'pro',
    bool allowExpired = false,
  }) async {
    try {
      final parts = token.split('.');
      if (parts.length != 2) return null;
      final payload = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[0]))));
      if (payload is! Map<String, dynamic>) return null;

      final kid = payload['kid'];
      final key = kid is String ? _publicKeys[kid] : null;
      if (key == null) return null;

      final ok = await _ed.verify(
        utf8.encode(parts[0]),
        signature: Signature(
          base64Url.decode(base64Url.normalize(parts[1])),
          publicKey: SimplePublicKey(key, type: KeyPairType.ed25519),
        ),
      );
      if (!ok) return null;

      final iat = payload['iat'];
      final exp = payload['exp'];
      if (payload['v'] != 1 ||
          payload['pkg'] != packageName ||
          payload['install'] != installId ||
          payload['type'] != type ||
          iat is! int ||
          exp is! int) {
        return null;
      }
      if (!allowExpired && exp <= now) return null;
      return PlanToken(kid: kid as String, type: type, install: installId, iat: iat, exp: exp);
    } catch (_) {
      return null;
    }
  }
}
