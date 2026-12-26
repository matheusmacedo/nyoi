#!/bin/bash
# Builds Nyoi and puts it in /Applications, or in the folder you pass.
set -euo pipefail
DEST="${1:-/Applications}"
[[ -d "$DEST" ]] || { echo "No such folder: $DEST" >&2; exit 1; }
DEST=$(cd "$DEST" && pwd)
cd "$(dirname "$0")/.."
scripts/bundle.sh

pkill -x Nyoi || true
rm -rf "$DEST/Nyoi.app"
ditto Nyoi.app "$DEST/Nyoi.app"
echo "Installed $DEST/Nyoi.app"
echo "Start it with: open \"$DEST/Nyoi.app\""
