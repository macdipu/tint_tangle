# Release secrets

Four files are needed for a signed store build. All are gitignored:

| File | What |
|---|---|
| `android/key.properties` | Upload keystore passwords, alias, `storeFile` |
| `android/tint_tangle_upload.jks` | Upload keystore |
| `android/app/google-services.json` | Firebase Android config |
| `config/prod.json` | Real AdMob ids, privacy policy URL |

They are also committed **encrypted** as `secrets/secrets.tar.gpg` (gpg symmetric, AES-256). The repo is public, so the bundle is only as safe as its passphrase: 256 random bits, never committed.

The passphrase lives in two places:
- the owner's password manager;
- the GitHub Actions repository secret `SECRETS_PASSPHRASE`, which cannot be read back.

If the password manager copy is lost, a new passphrase must be made from the local files (see "Change something").

## New machine

```bash
git clone https://github.com/macdipu/tint_tangle.git && cd tint_tangle
bash scripts/secrets.sh restore     # asks for the passphrase
bash scripts/build_release.sh       # signed AAB (add --apk for an APK too)
```

Non-interactive: `SECRETS_PASSPHRASE='...' bash scripts/secrets.sh restore`, or `SECRETS_PASSPHRASE_FILE=path`.

## Build on GitHub

Actions > **release** > Run workflow. It restores the secrets, runs `scripts/check.sh`, builds the AAB (and the APK unless unticked) and uploads them as the artifact `tint_tangle-<version>` (30 days, with mapping and symbols). Uploading to Play stays manual.

`ci.yaml` restores only `google-services.json` for its debug APK. Without the secret (forks), Gradle skips the Google services plugin and the debug build still works.

## Change something

After editing any of the four files:

```bash
bash scripts/secrets.sh pack        # same passphrase
git add secrets/secrets.tar.gpg && git commit -m "chore(secrets): update bundle"
```

To rotate the passphrase:
1. Pack with the new one.
2. Update `SECRETS_PASSPHRASE` in GitHub (Settings > Secrets and variables > Actions).
3. Update the password manager.

Old commits still hold the bundle under the old passphrase, so rotating does not revoke an old leak.

If the upload key leaks, ask Play Console for an upload key reset (Play App Signing keeps the app signing key with Google).
