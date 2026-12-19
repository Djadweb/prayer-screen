#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="PrayerScreen"
DEST="/Applications/$APP_NAME.app"

"$ROOT/scripts/build_app.sh"

echo "==> stopping any running instance"
pkill -x "$APP_NAME" 2>/dev/null || true
sleep 1

echo "==> installing to $DEST"
rm -rf "$DEST"
ditto "$ROOT/build/$APP_NAME.app" "$DEST"
codesign --force --deep -s - "$DEST"
codesign --verify --deep --strict "$DEST"

echo "==> registering login item"
"$DEST/Contents/MacOS/$APP_NAME" --login-register
"$DEST/Contents/MacOS/$APP_NAME" --login-status

echo "==> launching"
open "$DEST"
sleep 2
pgrep -x "$APP_NAME" >/dev/null && echo "running: pid $(pgrep -x "$APP_NAME")" || { echo "NOT RUNNING"; exit 1; }
