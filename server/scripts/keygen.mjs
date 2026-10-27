// Generates everything the deployment needs, locally. Prints, never stores.
//   node scripts/keygen.mjs
// The three SECRET values go into `wrangler secret put` and nowhere else.
// The public key goes into the app (lib/billing/license_keys.dart).
import { generateKeyPairSync, randomBytes } from 'node:crypto';

const { publicKey, privateKey } = generateKeyPairSync('ed25519');
const spki = publicKey.export({ format: 'der', type: 'spki' });
const rawPublic = spki.subarray(spki.length - 32); // last 32 bytes are the raw key
const pkcs8 = privateKey.export({ format: 'der', type: 'pkcs8' });

console.log('SECRET  SIGNING_PRIVATE_KEY =', pkcs8.toString('base64'));
console.log('SECRET  HMAC_SECRET         =', randomBytes(32).toString('hex'));
console.log('SECRET  ADMIN_SECRET        =', randomBytes(18).toString('base64url'));
console.log('');
console.log('PUBLIC  (put in the app, kid k1) =', rawPublic.toString('base64'));
