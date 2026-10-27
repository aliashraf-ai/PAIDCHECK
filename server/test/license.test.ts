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
  assert.equal(row.install, INSTALL_A);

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

  let last = '';
  for (let i = 0; i < 25; i++) {
    last = (await post('/v1/activate', { key: 'PC-ZZZZ-ZZZZ-ZZZZ', installId: INSTALL_A }, { 'cf-connecting-ip': '9.9.9.9' })).body.status;
  }
  assert.equal(last, 'rate_limited');
  // Another address is unaffected.
  assert.equal((await post('/v1/activate', { key, installId: INSTALL_A }, { 'cf-connecting-ip': '8.8.8.8' })).body.status, 'ok');
});
