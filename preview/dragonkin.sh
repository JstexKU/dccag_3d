#!/bin/sh
set -eu
cd "$(dirname "$0")"
exec ./run.sh "$@" --script res://inspect_races.gd -- --city-walk --race-preview --robes --all-fit --dragonkin
