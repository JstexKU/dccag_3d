#!/bin/sh
# Run from a development build with Godot and Blender.
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
godot --headless --path game -s motion_test.gd >"$tmp/test.log" 2>&1
cat "$tmp/test.log"
grep -q 'Bestiary PASS' "$tmp/test.log"
grep -q 'Motion PASS' "$tmp/test.log"
if grep -q 'ERROR' "$tmp/test.log";then exit 1;fi
export DCCAG_CONTACTS="$tmp/equipment.jsonl"
godot --headless --path game -s motion_test.gd
blender -b Atelier.blend --python-exit-code 1 -P verify_clearance.py
