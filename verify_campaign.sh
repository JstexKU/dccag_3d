#!/bin/sh
set -eu
cd "$(dirname "$0")"
python3 campaign_test.py
tmp=$(mktemp -d)
export DCCAG_TEST_PATH="$tmp/expedition.slot"
for phase in write resume; do
 log="$tmp/$phase.log"
 timeout 90 godot --headless --path game -s campaign_test.gd -- --profile-test >"$log" 2>&1 || { cat "$log";exit 1; }
 cat "$log"
 grep -q "Campaign $phase PASS" "$log"
 if grep -q 'ERROR' "$log";then exit 1;fi
done
