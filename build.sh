#!/bin/sh
set -eu
cd "$(dirname "$0")/source"
CGO_ENABLED=0 go build -buildvcs=false -trimpath -ldflags="-s -w" -o ../game/dccag-core .
