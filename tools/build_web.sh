#!/usr/bin/env bash
# Rebuilds the UI theme and exports the web version into build/web.
# Usage: tools/build_web.sh            (then: python3 tools/serve_web.py <LAN IP> 8443)
# GODOT can point to another Godot binary; the default is `godot` from PATH.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"

echo "== import"
"$GODOT" --headless --path . --import >/dev/null 2>&1
echo "== theme"
"$GODOT" --headless --path . -s res://tools/build_roman_theme.gd -- theme | grep Saved
echo "== web export"
rm -rf build/web
mkdir -p build/web
"$GODOT" --headless --path . --export-release "Web" build/web/index.html >/dev/null 2>&1
cp ui/fonts/PxPlus_IBM_VGA_8x16.ttf build/web/vga.ttf  # for the loading screen
test -f build/web/index.pck || { echo "export failed: build/web/index.pck is missing" >&2; exit 1; }
echo "== done: build/web ($(du -sh build/web | cut -f1))"
