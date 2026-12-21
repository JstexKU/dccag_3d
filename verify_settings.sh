#!/bin/sh
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export DCCAG_TEST_PATH="$tmp/expedition.slot"
printf '[audio]\nmuted=true\neffects=false\n[video]\nfine=true\n' >"$DCCAG_TEST_PATH.ini"
for pass in write read; do
 if [ "$pass" = read ];then export CHECK_RELOAD=1;fi
 timeout 70 godot --headless --path game -s settings_test.gd -- --profile-test >"$tmp/log" 2>&1 || { cat "$tmp/log";exit 1; }
 cat "$tmp/log"
 grep -q PASS "$tmp/log"
 if grep -q ERROR "$tmp/log";then exit 1;fi
done
