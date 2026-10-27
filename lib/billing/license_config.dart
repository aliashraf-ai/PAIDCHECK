/// Deployment settings for licensing. Fill these in after deploying the
/// Worker (see server/README.md); until then no token can verify, so Pro
/// stays off and nothing is ever sent.
library;

/// The only host the app talks to. HTTPS only.
const licenseServerUrl = 'https://paidcheck-license.YOUR-SUBDOMAIN.workers.dev';

const licensePackageName = 'com.paidcheck.app';

/// Ed25519 public keys by `kid`, each stored in pieces and joined at runtime
/// (PRD 13.6). Run `node scripts/keygen.mjs` in `server/`, paste the PUBLIC
/// value here split anywhere. Adding a second `kid` supports key rotation.
const Map<String, List<String>> licensePublicKeys = {
  'k1': ['PASTE_PUBLIC', '_KEY_BASE64_HERE'],
};
