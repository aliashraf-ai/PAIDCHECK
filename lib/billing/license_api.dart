/// What the license server can answer. `unreachable` covers every network or
/// server fault: the caller keeps whatever token it has until it expires.
enum LicenseOutcome { ok, invalidKey, revoked, boundElsewhere, rateLimited, unreachable }

class LicenseReply {
  final LicenseOutcome outcome;
  final String? token;

  const LicenseReply(this.outcome, [this.token]);
}

/// The two calls the app makes. `license_client.dart` is the only
/// implementation that touches the network.
abstract interface class LicenseApi {
  Future<LicenseReply> activate({required String key, required String installId});

  Future<LicenseReply> refresh({required String key, required String installId});
}

/// Answers to "use one free check" (server-side weekly count, PRD 13.1).
/// `unreachable` also covers rate limiting: the person is asked to connect.
enum FreeOutcome { ok, limitReached, unreachable }

class FreeReply {
  final FreeOutcome outcome;

  /// Free checks used so far this week, as the server counts them.
  final int used;

  const FreeReply(this.outcome, {this.used = 0});
}

abstract interface class FreeCheckApi {
  Future<FreeReply> useFreeCheck({required String deviceKey, required String installId});
}
