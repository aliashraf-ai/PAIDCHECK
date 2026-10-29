import { handleAdmin } from './admin.ts';
import { useFreeCheck } from './free.ts';
import { type Env, exchange } from './license.ts';

const json = (data: unknown, status = 200) =>
  new Response(JSON.stringify(data), {
    status,
    headers: { 'content-type': 'application/json', 'cache-control': 'no-store' },
  });

/// Request handling, separate from the Worker export so tests can call it with a fake KV and clock.
/// Nothing here logs request bodies, keys or install IDs.
export async function handle(req: Request, env: Env, now: number = Date.now()): Promise<Response> {
  const url = new URL(req.url);

  if (url.pathname === '/admin' || url.pathname.startsWith('/admin/')) {
    return handleAdmin(req, env, url, now);
  }

  if (req.method === 'POST' && url.pathname === '/v1/free-check') {
    const b = (await req.json().catch(() => null)) as { deviceKey?: unknown; installId?: unknown } | null;
    const out = b && typeof b === 'object' ? await useFreeCheck(env, b, now) : null;
    return out ? json(out) : json({ status: 'bad_request' }, 400);
  }

  const route = req.method === 'POST' ? url.pathname : '';
  if (route !== '/v1/activate' && route !== '/v1/refresh') return json({ status: 'not_found' }, 404);

  const body = (await req.json().catch(() => null)) as { key?: unknown; installId?: unknown } | null;
  if (!body || typeof body !== 'object') return json({ status: 'bad_request' }, 400);

  const ip = req.headers.get('cf-connecting-ip') ?? 'unknown';
  const out = await exchange(env, { key: body.key, installId: body.installId }, ip, now, route === '/v1/activate');
  return out ? json(out) : json({ status: 'bad_request' }, 400);
}

export default {
  async fetch(req: Request, env: Env): Promise<Response> {
    try {
      return await handle(req, env);
    } catch {
      return json({ status: 'server_error' }, 500);
    }
  },
};
