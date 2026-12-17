#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/export
godot --headless --path godot_project --import >.build/import.log 2>&1 || { tail -50 .build/import.log; exit 1; }
godot --headless --path godot_project --export-release Web >.build/export.log 2>&1 || { tail -50 .build/export.log; exit 1; }
if grep -E 'ERROR:' .build/export.log; then exit 1; fi
godot --headless --quit-after 600 --main-pack "$PWD/.build/export/game.pck" --script "$PWD/web/verify_pack.gd" 2>&1 | tee .build/pack.log
grep -q 'PCK verified:' .build/pack.log
if grep -E 'invalid UID|ERROR:' .build/pack.log; then exit 1; fi
node web/package.mjs
