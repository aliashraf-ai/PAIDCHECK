/// The ONLY file in the app that uses the network (PRD 4, 12.6). One host,
/// three endpoints. Request bodies are exactly `{key, installId}` (activate,
/// refresh) or `{deviceKey, installId}` (free check). Enforced by
/// `test/architecture_test.dart`.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'license_api.dart';

class LicenseClient implements LicenseApi, FreeCheckApi {
  static const _timeout = Duration(seconds: 10);
  static const _maxReplyBytes = 16 * 1024;

  final Uri _base;

  LicenseClient(String baseUrl) : _base = Uri.parse(baseUrl);

  @override
  Future<LicenseReply> activate({required String key, required String installId}) async =>
      _licenseReply(await _post('/v1/activate', jsonEncode({'key': key, 'installId': installId})));

  @override
  Future<LicenseReply> refresh({required String key, required String installId}) async =>
      _licenseReply(await _post('/v1/refresh', jsonEncode({'key': key, 'installId': installId})));

  @override
  Future<FreeReply> useFreeCheck({required String deviceKey, required String installId}) async {
    final body = await _post(
      '/v1/free-check',
      jsonEncode({'deviceKey': deviceKey, 'installId': installId}),
    );
    final used = body?['used'];
    return switch (body?['status']) {
      'ok' when used is int => FreeReply(FreeOutcome.ok, used: used),
      'limit_reached' => FreeReply(FreeOutcome.limitReached, used: used is int ? used : 5),
      _ => const FreeReply(FreeOutcome.unreachable),
    };
  }

  LicenseReply _licenseReply(Map<String, dynamic>? body) {
    return switch (body?['status']) {
      'ok' when body?['token'] is String => LicenseReply(LicenseOutcome.ok, body!['token'] as String),
      'invalid_key' => const LicenseReply(LicenseOutcome.invalidKey),
      'revoked' => const LicenseReply(LicenseOutcome.revoked),
      'bound_elsewhere' => const LicenseReply(LicenseOutcome.boundElsewhere),
      'rate_limited' => const LicenseReply(LicenseOutcome.rateLimited),
      _ => const LicenseReply(LicenseOutcome.unreachable),
    };
  }

  /// The decoded JSON reply, or null for any network or server fault.
  Future<Map<String, dynamic>?> _post(String path, String json) async {
    if (_base.scheme != 'https' || _base.host.isEmpty || _base.host.contains('YOUR-SUBDOMAIN')) {
      return null; // not configured: send nothing
    }
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final req = await client.postUrl(_base.replace(path: path)).timeout(_timeout);
      req.headers.contentType = ContentType.json;
      req.add(utf8.encode(json));
      final res = await req.close().timeout(_timeout);
      if (res.statusCode != 200) return null;

      final bytes = <int>[];
      await for (final chunk in res.timeout(_timeout)) {
        bytes.addAll(chunk);
        if (bytes.length > _maxReplyBytes) return null;
      }
      final body = jsonDecode(utf8.decode(bytes));
      return body is Map<String, dynamic> ? body : null;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}
