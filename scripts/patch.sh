#!/usr/bin/env bash
# Ship a Dart-only OTA patch to the latest iOS release.
# Uses the same backend-credential resolution as build-ipa.sh so a patch never
# silently changes which backend the installed app talks to.
set -euo pipefail

cd "$(dirname "$0")/.."
. scripts/backend-env.sh

# Patch the newest release that actually exists, not the version pubspec
# names. The bump lands before `make ipa` builds it (see build-ipa.sh), so
# pubspec routinely names a release that doesn't exist yet — and the app
# installed on every device is still the previous one regardless.
RELEASES=$(shorebird releases list --platform=ios 2>&1) || {
  echo "error: could not list Shorebird releases" >&2
  printf '%s\n' "$RELEASES" >&2
  exit 1
}

# Rows: <id> <version> ios: active <flutter>. Sort by build number rather than
# trusting the listing order — the CLI prints newest first, and relying on that
# silently picks the *oldest* release if it ever changes.
TARGET=$(awk '$2 ~ /^[0-9]+\.[0-9]+\.[0-9]+\+[0-9]+$/ { print $2 }' <<<"$RELEASES" \
  | sort -t+ -k2 -n | tail -1)
if [ -z "$TARGET" ]; then
  echo "error: no ios releases exist yet — run \`make ipa\` first" >&2
  exit 1
fi

PUBSPEC=$(sed -n 's/^version: //p' pubspec.yaml | tr -d '[:space:]')
if [ "$PUBSPEC" != "$TARGET" ]; then
  echo "note: pubspec is $PUBSPEC but no release exists for it; patching $TARGET" >&2
  echo "      run \`make ipa\` to ship $PUBSPEC." >&2
fi

# --allow-asset-diffs: waives benign bundle diffs (NOTICES.Z regenerates when
# deps change). CAUTION: it also silences real asset changes — patches never
# deliver assets, so new images/fonts/asset files require a version bump and
# a fresh `make ipa`, not a patch.
shorebird patch ios --no-codesign --allow-asset-diffs \
  --release-version="$TARGET" -- \
  --dart-define=SUPABASE_URL="$SUPABASE_URL" \
  --dart-define=SUPABASE_ANON_KEY="$SUPABASE_ANON_KEY"
