import { hmacHex } from './crypto.ts';
import { type Env, installHash, installRef, shortId } from './license.ts';

export const FREE_PER_WEEK = 5;
const WEEKS_KEPT = 8;
const DEVICE_KEY = /^[0-9a-f]{64}$/;
const INSTALL = /^[A-Za-z0-9_-]{16,64}$/;

/// Monday 00:00 Pakistan time (UTC+5) at or before `now`, as UTC ms. Server clock only.
export function weekStartMs(now: number): number {
  const offset = 5 * 3_600_000;
  const day = 86_400_000;
  const days = Math.floor((now + offset) / day);
  const sinceMonday = (days + 3) % 7; // 1970-01-01 was a Thursday
  return (days - sinceMonday) * day - offset;
}

/// One phone's free checks for one week. Keyed by HMAC(deviceKey), so the raw device key is never stored.
export interface FreeRecord {
  week: number;
  used: number;
  /// `installHash` of the install that last used a check (older records hold the raw ID until they expire).
  lastInstall: string;
  firstAt: number;
  lastAt: number;
}

export type FreeOutcome =
  | { status: 'ok'; used: number; left: number; week: number }
  | { status: 'limit_reached'; used: number; left: 0; week: number };

export const freeName = (week: number, device: string) => `free:${week}:${device}`;

/// Uses one free check for this phone this week, if any are left. Null = malformed request.
export async function useFreeCheck(
  env: Env,
  body: { deviceKey: unknown; installId: unknown },
  now: number,
): Promise<FreeOutcome | null> {
  if (typeof body.deviceKey !== 'string' || !DEVICE_KEY.test(body.deviceKey)) return null;
  if (typeof body.installId !== 'string' || !INSTALL.test(body.installId)) return null;

  const week = weekStartMs(now);
  const name = freeName(week, await hmacHex(env.HMAC_SECRET, `device:${body.deviceKey}`));
  const install = await installHash(env, body.installId);
  const raw = await env.KEYS.get(name);
  const rec: FreeRecord = raw
    ? (JSON.parse(raw) as FreeRecord)
    : { week, used: 0, lastInstall: install, firstAt: now, lastAt: now };

  if (rec.used >= FREE_PER_WEEK) return { status: 'limit_reached', used: rec.used, left: 0, week };

  rec.used += 1;
  rec.lastInstall = install;
  rec.lastAt = now;
  await env.KEYS.put(name, JSON.stringify(rec), { expirationTtl: WEEKS_KEPT * 7 * 86_400 });
  return { status: 'ok', used: rec.used, left: FREE_PER_WEEK - rec.used, week };
}

/// Free usage for the admin page: newest week first, then most recently seen.
/// `lastInstall` is only a short hash prefix, never a raw install ID.
export async function listFree(env: Env): Promise<Array<FreeRecord & { device: string }>> {
  const rows: Array<FreeRecord & { device: string }> = [];
  let cursor: string | undefined;
  do {
    const page = await env.KEYS.list({ prefix: 'free:', cursor });
    for (const k of page.keys) {
      const raw = await env.KEYS.get(k.name);
      if (!raw) continue;
      const rec = JSON.parse(raw) as FreeRecord;
      const lastInstall = shortId(await installRef(env, rec.lastInstall));
      rows.push({ ...rec, lastInstall, device: k.name.split(':')[2] });
    }
    cursor = page.list_complete ? undefined : page.cursor;
  } while (cursor && rows.length < 1000);
  return rows.sort((a, b) => b.week - a.week || b.lastAt - a.lastAt);
}
