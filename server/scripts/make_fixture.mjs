// Writes test/fixtures/license/token_fixture.json: a token signed by the server's own
// signing code with a throwaway key, so the Dart verifier is tested against real server output.
//   node --experimental-strip-types scripts/make_fixture.mjs
import { generateKeyPairSync } from 'node:crypto';
import { mkdirSync, writeFileSync } from 'node:fs';
import { signToken } from '../src/crypto.ts';

const { publicKey, privateKey } = generateKeyPairSync('ed25519');
const spki = publicKey.export({ format: 'der', type: 'spki' });
const iat = Date.UTC(2026, 10, 1, 9, 0, 0);
const payload = {
  v: 1, kid: 'k1', type: 'pro', pkg: 'com.paidcheck.app',
  install: 'a'.repeat(32), iat, exp: iat + 7 * 86_400_000,
};
const token = await signToken(payload, privateKey.export({ format: 'der', type: 'pkcs8' }).toString('base64'));

mkdirSync('../test/fixtures/license', { recursive: true });
writeFileSync('../test/fixtures/license/token_fixture.json', JSON.stringify({
  publicKey: spki.subarray(spki.length - 32).toString('base64'), token, payload,
}, null, 2));
console.log('written');
