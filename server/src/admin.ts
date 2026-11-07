import { safeEqual } from './crypto.ts';
import {
  type Env, type KeyRecord, generateKey, installRef, keyId, kvName, loadRecord, saveRecord, shortId,
} from './license.ts';
import { ADMIN_PAGE } from './admin_page.ts';
import { FREE_PER_WEEK, listFree, weekStartMs } from './free.ts';

const json = (data: unknown, status = 200) =>
  new Response(JSON.stringify(data), {
    status,
    headers: { 'content-type': 'application/json', 'cache-control': 'no-store' },
  });

const deny = () =>
  new Response('Admin sign-in required', {
    status: 401,
    headers: { 'www-authenticate': 'Basic realm="PaidCheck admin", charset="UTF-8"' },
  });

/// HTTP Basic: any user name, the password is ADMIN_SECRET.
async function signedIn(req: Request, env: Env): Promise<boolean> {
  if (!env.ADMIN_SECRET) return false;
  const header = req.headers.get('authorization') ?? '';
  if (!header.startsWith('Basic ')) return false;
  try {
    const decoded = atob(header.slice(6));
    return await safeEqual(decoded.slice(decoded.indexOf(':') + 1), env.ADMIN_SECRET);
  } catch {
    return false;
  }
}

async function listKeys(env: Env) {
  const rows: Array<KeyRecord & { id: string; status: string }> = [];
  let cursor: string | undefined;
  do {
    const page = await env.KEYS.list({ prefix: 'key:', cursor });
    for (const k of page.keys) {
      const id = k.name.slice('key:'.length);
      const rec = await loadRecord(env, id);
      if (!rec) continue;
      const status = rec.revoked ? 'revoked' : rec.install ? 'in use' : 'unused';
      // `install` is shown as a short hash prefix only, never the stored value or a raw ID.
      const install = rec.install ? shortId(await installRef(env, rec.install)) : null;
      rows.push({ ...rec, install, id, status });
    }
    cursor = page.list_complete ? undefined : page.cursor;
  } while (cursor);
  return rows.sort((a, b) => b.createdAt - a.createdAt);
}

export async function handleAdmin(req: Request, env: Env, url: URL, now: number): Promise<Response> {
  if (!(await signedIn(req, env))) return deny();

  if (req.method === 'GET' && url.pathname === '/admin') {
    return new Response(ADMIN_PAGE, {
      headers: {
        'content-type': 'text/html; charset=utf-8',
        'cache-control': 'no-store',
        'content-security-policy': "default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; connect-src 'self'",
      },
    });
  }

  if (!url.pathname.startsWith('/admin/api/')) return json({ status: 'not_found' }, 404);
  if (req.method === 'GET' && url.pathname === '/admin/api/keys') return json(await listKeys(env));
  if (req.method === 'GET' && url.pathname === '/admin/api/free') {
    return json({ currentWeek: weekStartMs(now), max: FREE_PER_WEEK, rows: await listFree(env) });
  }

  // Writes must come from the admin page itself (blocks cross-site form posts).
  if (req.method !== 'POST' || req.headers.get('x-admin') !== '1' || req.headers.get('origin') !== url.origin) {
    return json({ status: 'forbidden' }, 403);
  }

  if (url.pathname === '/admin/api/keys') {
    const body = (await req.json().catch(() => ({}))) as { label?: unknown };
    const label = typeof body.label === 'string' ? body.label.trim().slice(0, 60) : '';
    const key = generateKey();
    await saveRecord(env, await keyId(env, key), {
      label, createdAt: now, install: null, boundAt: null, revoked: false, revokedAt: null, lastSeen: null,
    });
    return json({ status: 'ok', key }); // the only time the key is ever visible
  }

  const m = /^\/admin\/api\/keys\/([0-9a-f]{64})\/(revoke|unbind)$/.exec(url.pathname);
  if (!m) return json({ status: 'not_found' }, 404);
  const rec = await loadRecord(env, m[1]);
  if (!rec) return json({ status: 'not_found' }, 404);
  if (m[2] === 'revoke') {
    rec.revoked = true;
    rec.revokedAt = now;
  } else {
    rec.install = null;
    rec.boundAt = null;
  }
  await env.KEYS.put(kvName(m[1]), JSON.stringify(rec));
  return json({ status: 'ok' });
}
