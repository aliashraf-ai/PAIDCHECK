/// The ONLY file in the app that uses the network (PRD 4, 12.6). One host,
/// two endpoints, and a request body of exactly `{key, installId}`.
/// Enforced by `test/billing/licensing_test.dart`.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'license_api.dart';

class LicenseClient implements LicenseApi {
  static const _timeout = Duration(seconds: 10);
  static const _maxReplyBytes = 16 * 1024;

  final Uri _base;

  LicenseClient(String baseUrl) : _base = Uri.parse(baseUrl);

  @override
  Future<LicenseReply> activate({required String key, required String installId}) =>
      _post('/v1/activate', key, installId);

  @override
  Future<LicenseReply> refresh({required String key, required String installId}) =>
      _post('/v1/refresh', key, installId);

  Future<LicenseReply> _post(String path, String key, String installId) async {
    const down = LicenseReply(LicenseOutcome.unreachable);
    if (_base.scheme != 'https' || _base.host.isEmpty || _base.host.contains('YOUR-SUBDOMAIN')) {
      return down; // not configured: send nothing
    }
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final req = await client.postUrl(_base.replace(path: path)).timeout(_timeout);
      req.headers.contentType = ContentType.json;
      req.add(utf8.encode(jsonEncode({'key': key, 'installId': installId})));
      final res = await req.close().timeout(_timeout);
      if (res.statusCode != 200) return down;

      final bytes = <int>[];
      await for (final chunk in res.timeout(_timeout)) {
        bytes.addAll(chunk);
        if (bytes.length > _maxReplyBytes) return down;
      }
      final body = jsonDecode(utf8.decode(bytes));
      if (body is! Map<String, dynamic>) return down;
      return switch (body['status']) {
        'ok' when body['token'] is String => LicenseReply(LicenseOutcome.ok, body['token'] as String),
        'invalid_key' => const LicenseReply(LicenseOutcome.invalidKey),
        'revoked' => const LicenseReply(LicenseOutcome.revoked),
        'bound_elsewhere' => const LicenseReply(LicenseOutcome.boundElsewhere),
        'rate_limited' => const LicenseReply(LicenseOutcome.rateLimited),
        _ => down,
      };
    } catch (_) {
      return down;
    } finally {
      client.close(force: true);
    }
  }
}
