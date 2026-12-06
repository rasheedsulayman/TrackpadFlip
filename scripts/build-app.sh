#!/usr/bin/env bash
# Builds "build/Trackpad Flip.app" from the Swift package.
#
# Optional environment:
#   ARCHS          architectures to build (default: "arm64 x86_64", a universal app)
#   VERSION        sets CFBundleShortVersionString, e.g. 1.2.0
#   BUILD_NUMBER   sets CFBundleVersion
#   SIGN_IDENTITY  codesigning identity (default: "-", ad hoc)
set -euo pipefail
cd "$(dirname "$0")/.."

APP="build/Trackpad Flip.app"
EXECUTABLE="TrackpadFlip"

arch_flags=()
for arch in ${ARCHS:-arm64 x86_64}; do arch_flags+=(--arch "$arch"); done

swift build -c release "${arch_flags[@]}"
bin_dir="$(swift build -c release "${arch_flags[@]}" --show-bin-path)"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$bin_dir/$EXECUTABLE" "$APP/Contents/MacOS/$EXECUTABLE"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

plist="$APP/Contents/Info.plist"
if [[ -n "${VERSION:-}" ]]; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$plist"
fi
if [[ -n "${BUILD_NUMBER:-}" ]]; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleVersion $BUILD_NUMBER" "$plist"
fi

codesign --force --timestamp=none --sign "${SIGN_IDENTITY:--}" "$APP"
codesign --verify --strict "$APP"

version="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$plist")"
echo "Built $APP $version ($(lipo -archs "$APP/Contents/MacOS/$EXECUTABLE"))"
