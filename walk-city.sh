#!/bin/sh
# A separate, non-saving party starts on the square in manual mode.
set -eu
cd "$(dirname "$0")"
exec sh ./run.sh "$@" -- --city-walk
