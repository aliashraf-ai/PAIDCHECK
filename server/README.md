# PaidCheck license server

A Cloudflare Worker plus one KV namespace. It does three things:

| Endpoint | What it does |
|---|---|
| `POST /v1/activate` `{key, installId}` | Binds the key to the first phone that uses it, refuses every other phone, returns a signed 7-day token. |
| `POST /v1/refresh` `{key, installId}` | A new 7-day token, or `{"status":"revoked"}`. |
| `POST /v1/free-check` `{deviceKey, installId}` | Uses one of the phone's 5 free checks for the current Pakistan week (Monday 00:00 PKT). Counted by HMAC of the device key, so reinstalling or clearing data gives nothing back. Replies `ok` (with `used`) or `limit_reached`. |
| `/admin` | Create keys (`PC-XXXX-XXXX-XXXX`), list them with status and phone, revoke, unbind. Password = `ADMIN_SECRET`. |

Keys, install IDs and device keys are stored only as HMACs. The key is shown once, when you create it.
`/admin` shows an 8-character prefix of each install's hash, never the install ID itself.
Nothing is logged. Replies are `{status: ...}`: `ok`, `invalid_key`, `revoked`,
`bound_elsewhere`, `rate_limited`.

## Deploy (about 10 minutes, free tier)

Run everything in PowerShell, from the `server` folder.

1. **Account.** Create a free account at https://dash.cloudflare.com/sign-up and verify your email.
   If you have never used Workers, open *Workers & Pages* once in the dashboard and pick a
   `workers.dev` subdomain when it asks.

2. **Install and log in.**
   ```powershell
   cd E:\PAIDCHECK\server
   npm install
   npx wrangler login
   ```
   A browser opens; click *Allow*.

3. **Make the three secrets and the public key.** This prints values and stores nothing.
   ```powershell
   node scripts/keygen.mjs
   ```
   Copy the output somewhere private (a password manager). You need all four lines.

4. **Create the KV namespace.**
   ```powershell
   npx wrangler kv namespace create KEYS
   ```
   It prints an `id`. Paste it into `wrangler.toml`, replacing `PASTE_KV_NAMESPACE_ID_HERE`.

5. **Upload the secrets.** Each command asks you to paste the value.
   ```powershell
   npx wrangler secret put SIGNING_PRIVATE_KEY
   npx wrangler secret put HMAC_SECRET
   npx wrangler secret put ADMIN_SECRET
   ```
   (If it says the Worker does not exist yet, answer `Y` to create it, or run step 6 first and repeat.)

6. **Deploy.**
   ```powershell
   npx wrangler deploy
   ```
   It prints your URL, for example `https://paidcheck-license.yourname.workers.dev`.

7. **Put the URL and public key in the app** (`lib/billing/license_config.dart`):
   - `licenseServerUrl` = the URL from step 6
   - `licensePublicKeys['k1']` = the PUBLIC value from step 3 (you can split it into two strings)

   If you use a custom domain instead of `workers.dev`, also add it to
   `android/app/src/main/res/xml/network_security_config.xml`.

8. **Create your first key.** Open `https://<your-url>/admin`, sign in with any user name and the
   `ADMIN_SECRET` as password, type who the key is for, press *Create key*, and copy the key.

9. **Try it** on a phone: Settings, License, Enter license key. Pro turns on and Settings shows
   "Valid until ...". Using the same key on a second phone says "already used on another phone";
   use *Unbind* in `/admin` to move a key to a new phone, *Revoke* to switch it off (the phone
   loses Pro the next time the app is opened while online).

## Redeploy after a code change

Secrets and the KV namespace stay as they are, so this is three commands from the `server` folder:

```powershell
cd E:\PAIDCHECK\server
npm test
npx wrangler deploy
```

Then open `https://<your-url>/admin`: your keys are still listed, and the Install column shows
8-character codes instead of long IDs. No app update is needed.

- **Existing bound keys keep working.** A key bound before the install-ID hashing change is upgraded
  to the hash the next time that phone opens the app online; the admin already shows it hashed.
- **Old free-check records** keep a raw install ID until they expire (8 weeks) or are used again; /admin
  shows them hashed meanwhile.
- **Do not change `HMAC_SECRET`.** Key IDs, device keys and install hashes all depend on it.
- **Rolling back after the upgrade:** older code cannot read hashed installs, so phones that already
  upgraded will see "already used on another phone". Use *Unbind* in `/admin` for those keys.

## Test it before deploying

```powershell
cd E:\PAIDCHECK\server
npm test
```

## Notes

- **Rotating the signing key:** run `keygen.mjs` again, add the new public key to the app under a
  new `kid` (keep the old one), ship the app, then change `SIGNING_KID` in `wrangler.toml` and
  upload the new `SIGNING_PRIVATE_KEY`.
- **Lost the ADMIN_SECRET:** run `npx wrangler secret put ADMIN_SECRET` again.
- **Lost the HMAC_SECRET:** all existing keys stop working (they can no longer be found). Keep it.
- The app asks the server about its key every time it opens or returns to the foreground while online. Offline, a phone keeps Pro for 7 days after its last successful check.
