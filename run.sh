#!/bin/sh
set -eu
cd "$(dirname "$0")"
chmod +x game/dccag-core
exec godot --path game "$@"
