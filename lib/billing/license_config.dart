/// Deployment settings for licensing: the deployed Worker and its public key
/// (see server/README.md). The host must also be the one trusted in
/// android/app/src/main/res/xml/network_security_config.xml.
library;

/// The only host the app talks to. HTTPS only.
const licenseServerUrl = 'https://paidcheck-license.paidcheck.workers.dev';

const licensePackageName = 'com.paidcheck.app';

/// Ed25519 public keys by `kid`, each stored in pieces and joined at runtime
/// (PRD 13.6). Adding a second `kid` supports key rotation.
const Map<String, List<String>> licensePublicKeys = {
  'k1': ['m8cozBPhMuG9K4knrzhI6N54M06F', 'QvXlE1uoydEunh8='],
};
