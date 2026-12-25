#!/bin/bash
# Builds Tallshot and puts it in /Applications, or in the folder you pass.
set -euo pipefail
DEST="${1:-/Applications}"
[[ -d "$DEST" ]] || { echo "No such folder: $DEST" >&2; exit 1; }
DEST=$(cd "$DEST" && pwd)
cd "$(dirname "$0")/.."
scripts/bundle.sh

pkill -x Tallshot || true
rm -rf "$DEST/Tallshot.app"
ditto Tallshot.app "$DEST/Tallshot.app"
echo "Installed $DEST/Tallshot.app"
echo "Start it with: open \"$DEST/Tallshot.app\""
