import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paidcheck/billing/install_id.dart';
import 'package:paidcheck/billing/license_api.dart';
import 'package:paidcheck/billing/license_manager.dart';
import 'package:paidcheck/billing/plan_gate.dart';
import 'package:paidcheck/billing/plan_token.dart';
import 'package:paidcheck/billing/secret_store.dart';
import 'package:paidcheck/billing/trusted_clock.dart';
import 'package:paidcheck/core/db/database.dart';
import 'package:paidcheck/core/db/free_usage_repository.dart';
import 'package:paidcheck/core/db/lifecycle_repository.dart';
import 'package:paidcheck/core/models/repositories.dart';
import 'package:paidcheck/core/time.dart';

import '../check/check_rig.dart' show FakeDevice, FakeFreeServer;

const _pkg = 'com.paidcheck.app';
int _utc(int y, int mo, int d, [int h = 0, int mi = 0]) =>
    DateTime.utc(y, mo, d, h, mi).millisecondsSinceEpoch;

String _b64(List<int> b) => base64Url.encode(b).replaceAll('=', '');

class _MemoryUsage implements FreeUsageRepository {
  final Map<int, int> weeks = {};
  @override
  Future<int> usedIn(int weekStart) async => weeks[weekStart] ?? 0;
  @override
  Future<void> increment(int weekStart) async => weeks[weekStart] = (weeks[weekStart] ?? 0) + 1;
  @override
  Future<void> raiseTo(int weekStart, int used) async {
    if (used > (weeks[weekStart] ?? 0)) weeks[weekStart] = used;
  }
}

/// Stands in for the server: signs real Ed25519 tokens with a throwaway key.
class _FakeServer implements LicenseApi {
  final Ed25519 ed = Ed25519();
  late final SimpleKeyPair pair;
  late final List<int> publicKey;
  LicenseOutcome next = LicenseOutcome.ok;
  String? installOverride;
  Clock? clock;
  int refreshCalls = 0;
  String installId = '';

  Future<void> init() async {
    pair = await ed.newKeyPair();
    publicKey = (await pair.extractPublicKey()).bytes;
  }

  Future<String> mint(String install, int iat, {int days = 7, String kid = 'k1'}) async {
    final payload = _b64(utf8.encode(jsonEncode({
      'v': 1, 'kid': kid, 'type': 'pro', 'pkg': _pkg, 'install': install,
      'iat': iat, 'exp': iat + days * Span.day,
    })));
    final sig = await ed.sign(utf8.encode(payload), keyPair: pair);
    return '$payload.${_b64(sig.bytes)}';
  }

  Future<LicenseReply> _reply() async => next == LicenseOutcome.ok
      ? LicenseReply(next, await mint(installOverride ?? installId, clock!.nowMillis()))
      : LicenseReply(next);

  @override
  Future<LicenseReply> activate({required String key, required String installId}) => _reply();

  @override
  Future<LicenseReply> refresh({required String key, required String installId}) {
    refreshCalls++;
    return _reply();
  }
}

class _Rig {
  final device = FixedClock(_utc(2026, 11, 4, 10));
  final store = MemorySecretStore();
  final server = _FakeServer();
  late final TrustedClock clock;
  late final LicenseManager manager;
  late final PlanGate gate;
  final usage = _MemoryUsage();
  final free = FakeFreeServer();
  final deviceKey = FakeDevice();

  static Future<_Rig> create() async {
    final r = _Rig();
    await r.server.init();
    r.clock = TrustedClock(r.device, r.store);
    final install = InstallId(r.store);
    r.server.installId = await install.get();
    r.server.clock = r.clock;
    r.manager = LicenseManager(
      store: r.store,
      api: r.server,
      verifier: TokenVerifier(publicKeys: {'k1': r.server.publicKey}, packageName: _pkg),
      install: install,
      clock: r.clock,
    );
    r.gate = PlanGate(
      license: r.manager,
      usage: r.usage,
      clock: r.clock,
      api: r.free,
      device: r.deviceKey,
      install: install,
    );
    return r;
  }

  void advance(int ms) => device.now += ms;
}

void main() {
  test('1 · token verifier: real server output verifies; any change, wrong install/package/kid or expiry gives nothing', () async {
    final fx = jsonDecode(File('test/fixtures/license/token_fixture.json').readAsStringSync()) as Map<String, dynamic>;
    final token = fx['token'] as String;
    final key = base64.decode(fx['publicKey'] as String);
    final iat = (fx['payload'] as Map)['iat'] as int;
    final exp = (fx['payload'] as Map)['exp'] as int;
    final install = 'a' * 32;
    final v = TokenVerifier(publicKeys: {'k1': key}, packageName: _pkg);

    final ok = await v.verify(token, installId: install, now: iat + Span.hour);
    expect(ok, isNotNull);
    expect(ok!.exp, exp);
    expect(ok.toString(), isNot(contains(token)));

    expect(await v.verify(token, installId: install, now: exp), isNull, reason: 'expired exactly at exp');
    expect((await v.verify(token, installId: install, now: exp + Span.day, allowExpired: true))?.exp, exp);
    expect(await v.verify(token, installId: 'b' * 32, now: iat), isNull);
    expect(await v.verify(token, installId: install, now: iat, type: 'free'), isNull);
    expect(await TokenVerifier(publicKeys: {'k1': key}, packageName: 'com.other').verify(token, installId: install, now: iat), isNull);
    expect(await TokenVerifier(publicKeys: {'k9': key}, packageName: _pkg).verify(token, installId: install, now: iat), isNull);

    // One changed character in the payload or in the signature.
    for (final i in [3, token.length - 5]) {
      final c = token[i] == 'A' ? 'B' : 'A';
      final bad = token.replaceRange(i, i + 1, c);
      expect(await v.verify(bad, installId: install, now: iat), isNull, reason: 'changed char $i');
    }
    for (final junk in ['', 'x', 'a.b', 'a.b.c', '${token.split('.')[0]}.']) {
      expect(await v.verify(junk, installId: install, now: iat), isNull);
    }

    // Key rotation: old and new keys side by side; split key parts join at runtime.
    final other = await Ed25519().newKeyPair();
    final rotated = TokenVerifier(
      publicKeys: {'k0': (await other.extractPublicKey()).bytes, 'k1': key},
      packageName: _pkg,
    );
    expect(await rotated.verify(token, installId: install, now: iat), isNotNull);
    final b64 = fx['publicKey'] as String;
    final split = TokenVerifier.fromParts({'k1': [b64.substring(0, 10), b64.substring(10)]}, packageName: _pkg);
    expect(await split.verify(token, installId: install, now: iat), isNotNull);
    final placeholder = TokenVerifier.fromParts({'k1': ['PASTE_PUBLIC', '_KEY_BASE64_HERE']}, packageName: _pkg);
    expect(await placeholder.verify(token, installId: install, now: iat), isNull);
  });

  test('2 · gate: 5 free checks per week counted by the server, none when offline or at the limit, Pro works offline', () async {
    // Weeks run Monday 00:00 PKT (UTC+5); the phone only mirrors the server's count for display.
    expect(weekStartOf(_utc(2026, 11, 8, 18, 59)), _utc(2026, 11, 1, 19));
    expect(weekStartOf(_utc(2026, 11, 8, 19)), _utc(2026, 11, 8, 19));

    final r = await _Rig.create();
    expect((await r.gate.info()).freeChecksLeft, 5);
    expect(await r.gate.canViewPayments(), isFalse, reason: 'Payments rows are Pro-only');

    for (var i = 1; i <= 5; i++) {
      expect((await r.gate.authorizeNewCheck()).allowed, isTrue, reason: 'check $i');
      expect((await r.gate.info()).freeChecksLeft, 5 - i);
    }
    expect((await r.gate.authorizeNewCheck()).denied, GateDenied.limitReached, reason: 'the 6th check is blocked');
    expect(r.free.calls, 6);

    // A stale or lower answer never gives checks back on the phone.
    r.free.used = 2;
    r.free.staleUsed = 1;
    expect((await r.gate.authorizeNewCheck()).allowed, isTrue);
    expect((await r.gate.info()).freeChecksLeft, 0);

    // Offline, or no device key: free checks are refused (the screen says to connect).
    final off = await _Rig.create();
    off.free.offline = true;
    expect((await off.gate.authorizeNewCheck()).denied, GateDenied.offline);
    off.free.offline = false;
    off.deviceKey.key = null;
    expect((await off.gate.authorizeNewCheck()).denied, GateDenied.offline);
    expect(off.free.calls, 1, reason: 'without a device key nothing is sent');

    // Pro: unlimited, offline, and the server is never asked.
    await r.manager.activate('pc-aaaa-bbbb-cccc');
    final before = r.free.calls;
    r.free.offline = true;
    for (var i = 0; i < 8; i++) {
      expect((await r.gate.authorizeNewCheck()).allowed, isTrue);
    }
    expect(r.free.calls, before);
    expect(await r.gate.canViewPayments(), isTrue);
  });
  test('3 · license lifecycle: activate, a refresh on every open, offline until expiry, revoked turns Pro off', () async {
    final r = await _Rig.create();
    expect((await r.manager.state()).status, LicenseStatus.none);

    // Server answers that are not "ok" never turn Pro on.
    for (final (o, want) in [
      (LicenseOutcome.invalidKey, ActivationResult.invalidKey),
      (LicenseOutcome.boundElsewhere, ActivationResult.boundElsewhere),
      (LicenseOutcome.rateLimited, ActivationResult.rateLimited),
      (LicenseOutcome.unreachable, ActivationResult.offline),
      (LicenseOutcome.revoked, ActivationResult.revoked),
    ]) {
      r.server.next = o;
      expect(await r.manager.activate('PC-AAAA-BBBB-CCCC'), want);
      expect((await r.manager.state()).isPro, isFalse);
    }

    // A token minted for some other install is refused.
    r.server.next = LicenseOutcome.ok;
    r.server.installOverride = 'f' * 32;
    expect(await r.manager.activate('PC-AAAA-BBBB-CCCC'), ActivationResult.offline);
    expect((await r.manager.state()).isPro, isFalse);
    r.server.installOverride = null;

    final t0 = r.clock.nowMillis();
    expect(LicenseManager.tidyKey(' pcaaaabbbbcccc '), 'PC-AAAA-BBBB-CCCC');
    expect(LicenseManager.formatKey('pc-dwrl-zd68-t9lg-extra'), 'PC-DWRL-ZD68-T9LG');
    expect(await r.manager.activate(' pc-aaaa-bbbb-cccc '), ActivationResult.activated);
    var s = await r.manager.state();
    expect(s.status, LicenseStatus.active);
    expect(s.expiresAt, t0 + 7 * Span.day);

    // Every open asks the server, even with a fresh token, and gets a new 7-day expiry.
    await r.manager.refreshOnOpen();
    expect(r.server.refreshCalls, 1);
    r.advance(Span.minute);
    // Opens at the same moment (start + resume) share one request.
    await Future.wait([r.manager.refreshOnOpen(), r.manager.refreshOnOpen()]);
    expect(r.server.refreshCalls, 2);
    expect((await r.manager.state()).expiresAt, r.clock.nowMillis() + 7 * Span.day);

    // Server unreachable: silent, Pro keeps working until the token runs out, then stops.
    r.server.next = LicenseOutcome.unreachable;
    r.advance(3 * Span.day);
    await r.manager.refreshOnOpen();
    expect((await r.manager.state()).isPro, isTrue);
    r.advance(5 * Span.day);
    await r.manager.refreshOnOpen();
    s = await r.manager.state();
    expect(s.status, LicenseStatus.expired);
    expect(s.isPro, isFalse);

    // Revoked on the server: Pro off at the next refresh, and no more calls until a new key.
    r.server.next = LicenseOutcome.revoked;
    r.advance(2 * Span.hour);
    await r.manager.refreshOnOpen();
    expect((await r.manager.state()).status, LicenseStatus.revoked);
    final calls = r.server.refreshCalls;
    r.advance(2 * Span.day);
    await r.manager.refreshOnOpen();
    expect(r.server.refreshCalls, calls);
    r.server.next = LicenseOutcome.ok;
    expect(await r.manager.activate('PC-DDDD-EEEE-FFFF'), ActivationResult.activated);
    expect((await r.manager.state()).isPro, isTrue);

    // A brand-new token does not delay a revoke: the very next open turns Pro off.
    r.server.next = LicenseOutcome.revoked;
    await r.manager.refreshOnOpen();
    expect((await r.manager.state()).status, LicenseStatus.revoked);
  });

  test('4 · free_usage: created by the v2→v3 migration and kept when all data is deleted', () async {
    // A v2 database: opening it runs the migration, which adds only free_usage.
    final v2 = PaidCheckDatabase.forTesting(
      NativeDatabase.memory(setup: (raw) => raw.execute('PRAGMA user_version = 2')),
    );
    final cols = (await v2.customSelect("SELECT name FROM pragma_table_info('free_usage')").get())
        .map((r) => r.read<String>('name'))
        .toList();
    expect(cols, ['week_start', 'used']);
    await v2.close();

    final db = PaidCheckDatabase.forTesting(NativeDatabase.memory());
    final usage = DriftFreeUsageRepository(db);
    const week = 1793000000000;
    expect(await usage.usedIn(week), 0);
    await usage.increment(week);
    await usage.increment(week);
    await usage.increment(week + Span.week);
    await DriftLifecycleRepository(db).deleteAll();
    expect(await usage.usedIn(week), 2, reason: 'Delete all data must not hand out new free checks');
    expect(await usage.usedIn(week + Span.week), 1);
    await db.close();
  });
}
