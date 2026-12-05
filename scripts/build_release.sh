#!/usr/bin/env bash
# Builds the signed Android App Bundle for Play. Needs config/prod.json and android/key.properties (both gitignored;
# restore them with: bash scripts/secrets.sh restore).
# Usage: bash scripts/build_release.sh [--apk]   (--apk also builds a signed release APK)
# SKIP_CHECKS=1 skips scripts/check.sh (the release workflow runs it as its own step).
set -euo pipefail
cd "$(dirname "$0")/.."

[ -f config/prod.json ] || { echo "Missing config/prod.json (copy config/dev.json, put real IDs)" >&2; exit 1; }
[ -f android/key.properties ] || { echo "Missing android/key.properties (release signing)" >&2; exit 1; }

# The real AdMob app id comes from config/prod.json. With storeBuild=true,
# Gradle also refuses the sample id and a missing upload key.
ADMOB_APP_ID=$(sed -n 's/.*"ADMOB_APP_ID"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' config/prod.json)
[ -n "$ADMOB_APP_ID" ] || { echo "config/prod.json needs ADMOB_APP_ID (ca-app-pub-...~...)" >&2; exit 1; }
if grep -q "3940256099942544" config/prod.json; then
  echo "config/prod.json still contains Google test ad ids" >&2
  exit 1
fi
# Play requires the privacy policy link inside the app (Settings).
PRIVACY_POLICY_URL=$(sed -n 's/.*"PRIVACY_POLICY_URL"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' config/prod.json)
case "$PRIVACY_POLICY_URL" in
  https://*) ;;
  *) echo "config/prod.json needs PRIVACY_POLICY_URL (https://...)" >&2; exit 1 ;;
esac

[ "${SKIP_CHECKS:-}" = 1 ] || bash scripts/check.sh
args=(--release --dart-define-from-file=config/prod.json --obfuscate --split-debug-info=build/symbols
  --android-project-arg=storeBuild=true --android-project-arg="admobAppId=$ADMOB_APP_ID")
flutter build appbundle "${args[@]}"
echo "AAB: build/app/outputs/bundle/release/app-release.aab"
if [ "${1:-}" = --apk ]; then
  flutter build apk "${args[@]}"
  echo "APK: build/app/outputs/flutter-apk/app-release.apk"
fi
