#!/usr/bin/env bash
# Packages "build/Trackpad Flip.app" into build/TrackpadFlip.dmg, with an Applications
# shortcut so it installs by drag and drop. Run scripts/build-app.sh first.
set -euo pipefail
cd "$(dirname "$0")/.."

APP="build/Trackpad Flip.app"
DMG="build/TrackpadFlip.dmg"

if [[ ! -d "$APP" ]]; then
  echo "Missing $APP. Run scripts/build-app.sh first." >&2
  exit 1
fi

staging="$(mktemp -d)"
trap 'rm -rf "$staging"' EXIT
ditto "$APP" "$staging/Trackpad Flip.app"
ln -s /Applications "$staging/Applications"

rm -f "$DMG"
# hdiutil occasionally fails with "Resource busy" on CI machines, so retry a few times.
for attempt in 1 2 3; do
  if hdiutil create -volname "Trackpad Flip" -srcfolder "$staging" -fs HFS+ -format UDZO -ov "$DMG"; then
    break
  fi
  if [[ $attempt == 3 ]]; then exit 1; fi
  sleep 5
done

hdiutil verify "$DMG"
echo "Created $DMG"
