#!/usr/bin/env bash
set -eu
cd "$(git rev-parse --show-toplevel)"
case ${1:-status} in
  status)
    git log -1 --oneline
    git status -sb -- . ':(exclude,icase)*.glb' ':(exclude,icase)*.blend*' |
      awk 'NR<=18; END {if(NR>18) print "Ещё файлов:", NR-18}'
    git status --short -- '*.glb' '*.blend*' | awk 'END {print "Изменённых файлов моделей:", NR}'
    ;;
  test)
    shift
    cd source
    log=$(mktemp /tmp/dccag-go.XXXXXXXX)
    cache=$(go env GOCACHE)
    if [[ ! -w $cache ]]; then
      export GOCACHE=/tmp/dccag-go-cache-$UID
      mkdir -m 700 "$GOCACHE" 2>/dev/null || [[ -O $GOCACHE && ! -L $GOCACHE ]]
    fi
    if go test ./... "$@" >"$log" 2>&1; then
      tail -n 3 "$log" | cut -c1-240
      unlink "$log"
    else
      tail -n 20 "$log" | cut -c1-240
      echo "Полный журнал $log" >&2
      exit 1
    fi
    ;;
  *) echo 'check.sh status | test [go test flags]' >&2; exit 2 ;;
esac
