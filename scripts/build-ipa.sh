#!/usr/bin/env bash
# Build an unsigned Shorebird release and package it as an IPA on the Desktop.
# The IPA is unsigned by design — Sideloadly signs it with your Apple ID on install.
#
# Backend credentials are baked in at compile time, resolved by
# scripts/backend-env.sh: explicit env vars > .env.prod > local stack via LAN IP.
#
# Shorebird refuses duplicate release versions, but only discovers the clash
# *after* the ~2min Xcode archive — so this checks up front and fails fast.
#
# This does NOT bump pubspec.yaml. The version is expected to be bumped and
# committed before the branch is pushed (.githooks/pre-push enforces that a
# release-worthy change carries a bump), so builds here are reproducible from
# the commit alone rather than mutating the working tree mid-build.
# OTA patches (`make patch`) don't need a bump.
set -euo pipefail

cd "$(dirname "$0")/.."
. scripts/backend-env.sh

CURRENT=$(sed -n 's/^version: //p' pubspec.yaml | tr -d '[:space:]')

# Pre-flight: fail (or bump) in ~1s rather than after a full archive.
# A listing failure is non-fatal — offline or a Shorebird outage shouldn't
# block a build; the release step will still catch a genuine duplicate.
if RELEASES=$(shorebird releases list --platform=ios 2>/dev/null); then
  # Match the whole version column, not a substring: a plain grep for
  # "1.0.0+4" would also hit "1.0.0+41".
  if awk -v v="$CURRENT" '$2 == v { found = 1 } END { exit !found }' <<<"$RELEASES"; then
    SEMVER=${CURRENT%%+*}
    BUILD=${CURRENT##*+}
    IFS=. read -r MAJOR MINOR PATCH <<<"$SEMVER"

    cat >&2 <<EOF
error: ios release $CURRENT already exists.

  Bump pubspec.yaml and commit it, then re-run. Pick by what changed:
    fixes/patches      → $MAJOR.$MINOR.$((PATCH + 1))+1
    new feature/subapp → $MAJOR.$((MINOR + 1)).0+1
    overhaul           → $((MAJOR + 1)).0.0+1
    rebuild same code  → $SEMVER+$((BUILD + 1))
EOF
    exit 1
  fi
fi

# --no-tree-shake-icons: ship the full Material icon font (~1.5 MB) so OTA
# patches can use icons the release didn't; a subsetted font can't be patched.
shorebird release ios --no-codesign --flutter-version=3.44.6 -- \
  --no-tree-shake-icons \
  --dart-define=SUPABASE_URL="$SUPABASE_URL" \
  --dart-define=SUPABASE_ANON_KEY="$SUPABASE_ANON_KEY"

APP="build/ios/archive/Runner.xcarchive/Products/Applications/Runner.app"
if [ ! -d "$APP" ]; then
  echo "error: $APP not found — release build did not produce an archive" >&2
  exit 1
fi

OUT="$HOME/Desktop/the-multitool-${CURRENT//+/-}.ipa"

STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT
mkdir "$STAGE/Payload"
cp -R "$APP" "$STAGE/Payload/"
(cd "$STAGE" && zip -qry app.ipa Payload)
mv "$STAGE/app.ipa" "$OUT"

echo "IPA ready: $OUT (unsigned — install with Sideloadly)"
