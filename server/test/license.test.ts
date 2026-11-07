import assert from 'node:assert/strict';
import { generateKeyPairSync } from 'node:crypto';
import { test } from 'node:test';
import { b64Decode } from '../src/crypto.ts';
import { handle } from '../src/index.ts';
import type { Env, KV } from '../src/license.ts';

class MemoryKV implements KV {
  data = new Map<string, string>();
  async get(k: string) { return this.data.get(k) ?? null; }
  async put(k: string, v: string) { this.data.set(k, v); }
  async delete(k: string) { this.data.delete(k); }
  async list({ prefix }: { prefix: string }) {
    return { keys: [...this.data.keys()].filter((k) => k.startsWith(prefix)).map((name) => ({ name })), list_complete: true };
  }
}

const pair = generateKeyPairSync('ed25519');
const ENV: Env = {
  KEYS: new MemoryKV(),
  ADMIN_SECRET: 'admin-pass',
  HMAC_SECRET: 'h'.repeat(64),
  SIGNING_PRIVATE_KEY: pair.privateKey.export({ format: 'der', type: 'pkcs8' }).toString('base64'),
  SIGNING_KID: 'k1',
};
const NOW = Date.UTC(2026, 10, 1, 9, 0, 0);
const HOST = 'https://license.test';
const INSTALL_A = 'a'.repeat(32);
const INSTALL_B = 'b'.repeat(32);
const adminAuth = (pw = ENV.ADMIN_SECRET) => 'Basic ' + btoa(`admin:${pw}`);

async function post(path: string, body: unknown, headers: Record<string, string> = {}, now = NOW) {
  const res = await handle(new Request(HOST + path, { method: 'POST', body: JSON.stringify(body), headers }), ENV, now);
  const text = await res.text();
  return { status: res.status, body: (text.startsWith('{') ? JSON.parse(text) : {}) as Record<string, any> };
}
const adminPost = (path: string, body: unknown = {}, pw?: string) =>
  post(path, body, { authorization: adminAuth(pw), 'x-admin': '1', origin: HOST });

async function newKey(label = 'Test shop'): Promise<string> {
  const r = await adminPost('/admin/api/keys', { label });
  assert.equal(r.body.status, 'ok');
  return r.body.key as string;
}

test('activate binds the key to the first install, refuses others, and signs a 7-day token', async () => {
  const key = await newKey();
  assert.match(key, /^PC-[A-HJ-NP-Z2-9]{4}-[A-HJ-NP-Z2-9]{4}-[A-HJ-NP-Z2-9]{4}$/);

  const first = await post('/v1/activate', { key, installId: INSTALL_A });
  assert.equal(first.body.status, 'ok');
  const [body, sig] = (first.body.token as string).split('.');
  const payload = JSON.parse(new TextDecoder().decode(b64Decode(body)));
  assert.deepEqual(payload, {
    v: 1, kid: 'k1', type: 'pro', pkg: 'com.paidcheck.app', install: INSTALL_A,
    iat: NOW, exp: NOW + 7 * 86_400_000,
  });
  const { verify } = await import('node:crypto');
  assert.ok(verify(null, Buffer.from(body), pair.publicKey, Buffer.from(b64Decode(sig))));

  assert.equal((await post('/v1/activate', { key, installId: INSTALL_B })).body.status, 'bound_elsewhere');
  assert.equal((await post('/v1/activate', { key: key.toLowerCase(), installId: INSTALL_A })).body.status, 'ok');
  assert.equal((await post('/v1/refresh', { key, installId: INSTALL_B })).body.status, 'bound_elsewhere');
  assert.equal((await post('/v1/activate', { key: 'PC-AAAA-AAAA-AAAA', installId: INSTALL_A })).body.status, 'invalid_key');
  assert.equal((await post('/v1/activate', { key })).status, 400);
});

test('revoke makes refresh say revoked; unbind frees the key for another phone; admin needs the secret', async () => {
  const key = await newKey('Second shop');
  await post('/v1/activate', { key, installId: INSTALL_A });
  assert.equal((await post('/v1/refresh', { key, installId: INSTALL_A }, {}, NOW + 86_400_000)).body.status, 'ok');

  const list = await handle(new Request(HOST + '/admin/api/keys', { headers: { authorization: adminAuth() } }), ENV, NOW);
  const row = ((await list.json()) as any[]).find((r) => r.label === 'Second shop');
  assert.equal(row.status, 'in use');
  assert.match(row.install, /^[0-9a-f]{8}$/, 'admin shows a short hash prefix, not the install ID');

  assert.equal((await adminPost(`/admin/api/keys/${row.id}/unbind`)).body.status, 'ok');
  assert.equal((await post('/v1/activate', { key, installId: INSTALL_B })).body.status, 'ok');

  assert.equal((await adminPost(`/admin/api/keys/${row.id}/revoke`)).body.status, 'ok');
  assert.equal((await post('/v1/refresh', { key, installId: INSTALL_B })).body.status, 'revoked');
  assert.equal((await post('/v1/activate', { key, installId: INSTALL_B })).body.status, 'revoked');

  // No secret, wrong secret, or a write without the admin header: nothing happens.
  const anon = await handle(new Request(HOST + '/admin'), ENV, NOW);
  assert.equal(anon.status, 401);
  assert.equal((await adminPost('/admin/api/keys', {}, 'wrong')).status, 401);
  const noHeader = await post('/admin/api/keys', {}, { authorization: adminAuth(), origin: HOST });
  assert.equal(noHeader.status, 403);
  const page = await handle(new Request(HOST + '/admin', { headers: { authorization: adminAuth() } }), ENV, NOW);
  assert.equal(page.status, 200);
});

test('only hashes are stored, and repeated wrong keys are rate limited', async () => {
  const key = await newKey('Hash check');
  const stored = JSON.stringify([...(ENV.KEYS as MemoryKV).data.entries()]);
  assert.ok(!stored.includes(key), 'the raw key must never be stored');
  assert.ok(!stored.includes(key.slice(3)), 'nor any part of it');

  // Install IDs are stored only as HMACs too, for a bound key and for a free check.
  assert.equal((await post('/v1/activate', { key, installId: INSTALL_A })).body.status, 'ok');
  await post('/v1/free-check', { deviceKey: 'c'.repeat(64), installId: INSTALL_B });
  const afterBind = JSON.stringify([...(ENV.KEYS as MemoryKV).data.entries()]);
  assert.ok(!afterBind.includes(INSTALL_A) && !afterBind.includes(INSTALL_B), 'no raw install ID is stored');
  for (const k of [...(ENV.KEYS as MemoryKV).data.keys()]) if (k.startsWith('free:')) await ENV.KEYS.delete(k); // keep the free-check test's counts clean

  // A record written before this change holds the raw ID: it still works for that phone only,
  // is upgraded to the hash on first use, and /admin never shows the raw value.
  const legacyKey = await newKey('Legacy');
  const list = await handle(new Request(HOST + '/admin/api/keys', { headers: { authorization: adminAuth() } }), ENV, NOW);
  const legacy = ((await list.json()) as any[]).find((r) => r.label === 'Legacy');
  const name = `key:${legacy.id}`;
  const rec = JSON.parse((await ENV.KEYS.get(name))!);
  await ENV.KEYS.put(name, JSON.stringify({ ...rec, install: INSTALL_B, boundAt: NOW }));
  assert.equal((await post('/v1/refresh', { key: legacyKey, installId: INSTALL_A })).body.status, 'bound_elsewhere');
  assert.equal((await post('/v1/refresh', { key: legacyKey, installId: INSTALL_B })).body.status, 'ok');
  assert.ok(!(await ENV.KEYS.get(name))!.includes(INSTALL_B), 'upgraded to the hash');
  assert.equal((await post('/v1/refresh', { key: legacyKey, installId: INSTALL_B })).body.status, 'ok');

  let last = '';
  for (let i = 0; i < 25; i++) {
    last = (await post('/v1/activate', { key: 'PC-ZZZZ-ZZZZ-ZZZZ', installId: INSTALL_A }, { 'cf-connecting-ip': '9.9.9.9' })).body.status;
  }
  assert.equal(last, 'rate_limited');
  // Another address is unaffected.
  assert.equal((await post('/v1/activate', { key, installId: INSTALL_A }, { 'cf-connecting-ip': '8.8.8.8' })).body.status, 'ok');
});

test('free checks: 5 per phone per Pakistan week, counted by HMAC(deviceKey), shown on /admin', async () => {
  const device = 'd'.repeat(64);
  const other = 'e'.repeat(64);
  const sun = Date.UTC(2026, 10, 8, 18, 59, 59); // Sunday 23:59:59 PKT
  const mon = Date.UTC(2026, 10, 8, 19, 0, 0); // Monday 00:00:00 PKT
  const ask = (deviceKey: string, installId: string, now: number) =>
    post('/v1/free-check', { deviceKey, installId }, {}, now);

  for (let i = 1; i <= 5; i++) {
    // Reinstalling (a new installId) on the same phone does not reset anything.
    const r = await ask(device, i % 2 ? INSTALL_A : INSTALL_B, sun - 1000 * i);
    assert.deepEqual([r.body.status, r.body.used, r.body.left], ['ok', i, 5 - i]);
  }
  const sixth = await ask(device, INSTALL_B, sun);
  assert.deepEqual([sixth.body.status, sixth.body.used, sixth.body.left], ['limit_reached', 5, 0]);
  assert.equal((await ask(other, INSTALL_A, sun)).body.used, 1, 'another phone has its own five');

  // Monday 00:00 Pakistan time starts a new week.
  const fresh = await ask(device, INSTALL_A, mon);
  assert.deepEqual([fresh.body.status, fresh.body.used], ['ok', 1]);

  assert.equal((await post('/v1/free-check', { deviceKey: 'short', installId: INSTALL_A })).status, 400);
  assert.equal((await post('/v1/free-check', { deviceKey: device })).status, 400);

  // The raw device key is never stored.
  const stored = JSON.stringify([...(ENV.KEYS as MemoryKV).data.entries()]);
  assert.ok(!stored.includes(device) && !stored.includes(other));

  // /admin lists the usage, and only with the password.
  assert.equal((await handle(new Request(HOST + '/admin/api/free'), ENV, mon)).status, 401);
  const res = await handle(new Request(HOST + '/admin/api/free', { headers: { authorization: adminAuth() } }), ENV, mon);
  const data = (await res.json()) as any;
  assert.equal(data.max, 5);
  const used = data.rows.map((r: any) => [r.week, r.used]).sort();
  assert.deepEqual(used, [[Date.UTC(2026, 10, 1, 19), 1], [Date.UTC(2026, 10, 1, 19), 5], [mon, 1]].sort());
  assert.equal(data.currentWeek, mon);
});
