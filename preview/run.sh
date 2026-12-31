#!/bin/sh
set -eu
cd "$(dirname "$0")"
export XDG_DATA_HOME="$PWD/preview-profile"
chmod +x game/dccag-core
if [ -f runtime/godot ]; then
    chmod +x runtime/godot
    exec ./runtime/godot --path game "$@"
fi
exec godot --path game "$@"
