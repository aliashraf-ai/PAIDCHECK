import { hmacHex, signToken } from './crypto.ts';

export interface KV {
  get(key: string): Promise<string | null>;
  put(key: string, value: string, opts?: { expirationTtl?: number }): Promise<void>;
  delete(key: string): Promise<void>;
  list(opts: { prefix: string; cursor?: string }): Promise<{
    keys: { name: string }[];
    list_complete: boolean;
    cursor?: string;
  }>;
}

export interface Env {
  KEYS: KV;
  /// wrangler secrets
  ADMIN_SECRET: string;
  HMAC_SECRET: string;
  SIGNING_PRIVATE_KEY: string;
  /// plain var in wrangler.toml
  SIGNING_KID: string;
}

/// What is stored per license key. The key itself is never stored, only its HMAC (the KV name),
/// and the install ID is stored only as its HMAC too (see `installHash`).
export interface KeyRecord {
  label: string;
  createdAt: number;
  /// `installHash` of the bound phone, or null. Records written before install IDs were hashed hold
  /// the raw ID; they are upgraded the next time that phone refreshes (and shown hashed in /admin).
  install: string | null;
  boundAt: number | null;
  revoked: boolean;
  revokedAt: number | null;
  lastSeen: number | null;
}

export const PACKAGE_NAME = 'com.paidcheck.app';
export const TOKEN_LIFETIME_MS = 7 * 24 * 60 * 60 * 1000;
const MAX_FAILURES_PER_HOUR = 20;
const ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // 32 symbols, no I O 0 1
const KEY_PATTERN = /^PC-[A-HJ-NP-Z2-9]{4}-[A-HJ-NP-Z2-9]{4}-[A-HJ-NP-Z2-9]{4}$/;
const INSTALL_PATTERN = /^[A-Za-z0-9_-]{16,64}$/;

export type Outcome =
  | { status: 'ok'; token: string; exp: number }
  | { status: 'invalid_key' | 'revoked' | 'bound_elsewhere' | 'rate_limited' };

export function normaliseKey(raw: unknown): string | null {
  if (typeof raw !== 'string') return null;
  const k = raw.trim().toUpperCase();
  return KEY_PATTERN.test(k) ? k : null;
}

export function isInstallId(v: unknown): v is string {
  return typeof v === 'string' && INSTALL_PATTERN.test(v);
}

/// `PC-XXXX-XXXX-XXXX`, 60 bits of randomness.
export function generateKey(): string {
  const bytes = crypto.getRandomValues(new Uint8Array(12));
  const chars = Array.from(bytes, (b) => ALPHABET[b & 31]);
  return `PC-${chars.slice(0, 4).join('')}-${chars.slice(4, 8).join('')}-${chars.slice(8).join('')}`;
}

export const keyId = (env: Env, key: string) => hmacHex(env.HMAC_SECRET, `key:${key}`);

/// The only form an install ID is stored in. The raw ID only ever lives in the signed token that goes back to that phone.
export const installHash = (env: Env, installId: string) => hmacHex(env.HMAC_SECRET, `install:${installId}`);

const HASH = /^[0-9a-f]{64}$/;

/// Hash form of a stored install value, whether it is already a hash or a legacy raw ID.
export async function installRef(env: Env, stored: string): Promise<string> {
  return HASH.test(stored) ? stored : installHash(env, stored);
}

/// What /admin shows for an install: a short prefix of its hash.
export const shortId = (hash: string) => hash.slice(0, 8);
export const kvName = (id: string) => `key:${id}`;

export async function loadRecord(env: Env, id: string): Promise<KeyRecord | null> {
  const raw = await env.KEYS.get(kvName(id));
  return raw ? (JSON.parse(raw) as KeyRecord) : null;
}

export const saveRecord = (env: Env, id: string, r: KeyRecord) =>
  env.KEYS.put(kvName(id), JSON.stringify(r));

async function issue(env: Env, install: string, now: number): Promise<Outcome> {
  const exp = now + TOKEN_LIFETIME_MS;
  const token = await signToken(
    { v: 1, kid: env.SIGNING_KID, type: 'pro', pkg: PACKAGE_NAME, install, iat: now, exp },
    env.SIGNING_PRIVATE_KEY,
  );
  return { status: 'ok', token, exp };
}

/// Too many wrong keys from one address in an hour. Counts only failures.
async function tooManyFailures(env: Env, ip: string, now: number): Promise<{ blocked: boolean; fail: () => Promise<void> }> {
  const slot = `rl:${await hmacHex(env.HMAC_SECRET, `ip:${ip}`)}:${Math.floor(now / 3_600_000)}`;
  const count = Number((await env.KEYS.get(slot)) ?? 0);
  return {
    blocked: count >= MAX_FAILURES_PER_HOUR,
    fail: () => env.KEYS.put(slot, String(count + 1), { expirationTtl: 3600 }),
  };
}

/// `bind`: activation may claim an unbound key. Refresh never binds.
export async function exchange(
  env: Env,
  body: { key: unknown; installId: unknown },
  ip: string,
  now: number,
  bind: boolean,
): Promise<Outcome | null> {
  const key = normaliseKey(body.key);
  if (!isInstallId(body.installId)) return null;
  const limiter = await tooManyFailures(env, ip, now);
  if (limiter.blocked) return { status: 'rate_limited' };

  const id = key ? await keyId(env, key) : null;
  const rec = id ? await loadRecord(env, id) : null;
  if (!id || !rec) {
    await limiter.fail();
    return { status: 'invalid_key' };
  }
  if (rec.revoked) return { status: 'revoked' };

  const install = await installHash(env, body.installId);
  if (rec.install === null) {
    if (!bind) return { status: 'bound_elsewhere' };
    rec.install = install;
    rec.boundAt = now;
  } else if (rec.install === body.installId) {
    rec.install = install; // legacy raw record from this same phone: store the hash from now on
  } else if (rec.install !== install) {
    return { status: 'bound_elsewhere' };
  }
  rec.lastSeen = now;
  await saveRecord(env, id, rec);
  return issue(env, body.installId, now);
}
