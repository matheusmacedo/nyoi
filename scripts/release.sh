#!/bin/bash
# Makes a notarized dist/Tallshot-<version>.dmg. It doesn't upload it anywhere except Apple's notary service.
# --test skips Apple, to check the DMG itself. Don't share a DMG made that way.
set -euo pipefail
cd "$(dirname "$0")/.."
TEST=${1:-}
PROFILE=tallshot-notary
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" Resources/Info.plist)

IDENTITY=""
if [[ "$TEST" != "--test" ]]; then
  if [[ "$(security find-identity -v -p codesigning)" =~ \"(Developer\ ID\ Application:[^\"]+)\" ]]; then
    IDENTITY="${BASH_REMATCH[1]}"
  else
    echo "No Developer ID Application certificate. Create one in Xcode > Settings > Accounts > Manage Certificates." >&2
    exit 1
  fi
  xcrun notarytool history --keychain-profile "$PROFILE" >/dev/null || {
    echo "No working notary login. Run: xcrun notarytool store-credentials $PROFILE" >&2
    exit 1
  }
fi

STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT

# notarytool can exit 0 for a rejected upload, so read the status.
notarize() {
  local result
  result=$(xcrun notarytool submit "$1" --keychain-profile "$PROFILE" --wait)
  echo "$result"
  [[ "$result" == *"status: Accepted"* ]] || { echo "Apple rejected $1" >&2; exit 1; }
}

scripts/bundle.sh --universal
if [[ -n "$IDENTITY" ]]; then
  # The app gets its own ticket, so it opens offline after it leaves the DMG.
  ditto -c -k --keepParent Tallshot.app "$STAGE/Tallshot.zip"
  notarize "$STAGE/Tallshot.zip"
  xcrun stapler staple Tallshot.app
fi

mkdir -p dist "$STAGE/dmg"
ditto Tallshot.app "$STAGE/dmg/Tallshot.app"
ln -s /Applications "$STAGE/dmg/Applications"
DMG="dist/Tallshot-$VERSION.dmg"
if [[ "$TEST" == "--test" ]]; then DMG="dist/Tallshot-$VERSION-test.dmg"; fi
hdiutil create -quiet -volname Tallshot -srcfolder "$STAGE/dmg" -format UDZO -ov "$DMG"
if [[ -n "$IDENTITY" ]]; then
  codesign --sign "$IDENTITY" --timestamp "$DMG"
  notarize "$DMG"
  xcrun stapler staple "$DMG"
  spctl -a -t open --context context:primary-signature -v "$DMG"
fi
echo "Made $DMG"
