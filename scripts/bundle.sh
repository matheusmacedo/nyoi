#!/bin/bash
# Builds Tallshot.app. --universal covers Apple silicon and Intel, and needs full Xcode.
set -euo pipefail
cd "$(dirname "$0")/.."

ARCHS=()
if [[ "${1:-}" == "--universal" ]]; then ARCHS=(--arch arm64 --arch x86_64); fi
BUILD=(swift build -c release --product Tallshot ${ARCHS[@]+"${ARCHS[@]}"})
"${BUILD[@]}"
BIN=$("${BUILD[@]}" --show-bin-path)

APP=Tallshot.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN/Tallshot" "$APP/Contents/MacOS/Tallshot"
cp Resources/Info.plist "$APP/Contents/Info.plist"
# Regenerate these with: swift scripts/make-icon.swift
cp Resources/AppIcon.icns Resources/MenuBarIcon.png Resources/MenuBarIcon@2x.png "$APP/Contents/Resources/"

# A stable identity keeps Screen Recording and Accessibility grants across rebuilds.
# No -v for the local one: a self-signed certificate counts as untrusted until set to Always Trust, and -v would hide it.
IDENTITY="-"
if [[ "$(security find-identity -v -p codesigning)" =~ \"(Developer\ ID\ Application:[^\"]+)\" ]]; then
  IDENTITY="${BASH_REMATCH[1]}"
elif [[ "$(security find-identity -p codesigning)" == *"Tallshot Dev"* ]]; then
  IDENTITY="Tallshot Dev"
fi
# Notarization needs the hardened runtime and a secure timestamp. Only Developer ID can use Apple's timestamp server.
OPTIONS=()
if [[ "$IDENTITY" == "Developer ID"* ]]; then OPTIONS=(--options runtime --timestamp); fi
codesign --force --sign "$IDENTITY" ${OPTIONS[@]+"${OPTIONS[@]}"} --identifier com.matheusmacedo.tallshot "$APP"
echo "Built $APP, signed with: $IDENTITY"
