#!/usr/bin/env bash
# Read commits into the gameplay repository only. Never check out or push models.
set -euo pipefail
cd "$(dirname "$0")"
repo=$(git rev-parse --show-toplevel)
models=${1:-"$repo/../dccag_3d"}
branch=refs/heads/feature/3d-models
published=refs/remotes/models/published
local_ref=refs/remotes/models/workstation

if [[ $(git symbolic-ref --quiet HEAD || :) == "$branch" ]]; then
    echo 'Запустите проверку из рабочей копии игры, не из ветки моделей.' >&2
    exit 2
fi
fetch_ref() {
    git fetch --no-tags --no-recurse-submodules --no-write-fetch-head "$1" "+$branch:$2"
    git log -1 --format='%h %s' "$2"
}
echo 'На GitHub'
fetch_ref origin "$published"
echo 'Просмотр опубликованных файлов — git ls-tree -r --name-only models/published -- game'
if [[ ! -d "$models/.git" && ! -f "$models/.git" ]]; then
    echo 'Локальная копия моделей не найдена. Для проверки укажите её путь первым аргументом.'
    exit 0
fi
models=$(cd "$models" && pwd -P)
if [[ "$models" == "$repo" ]]; then
    echo 'Соседняя копия моделей не подключена.'
    exit 0
fi
echo 'На рабочей станции'
fetch_ref "$models" "$local_ref"
echo 'Только на рабочей станции'
git log --oneline -12 "$published..$local_ref"
echo 'Только на GitHub'
git log --oneline -12 "$local_ref..$published"
echo 'Различия между версиями игровых ресурсов'
git diff --no-ext-diff --stat "$published" "$local_ref" -- game
echo 'Текущая ветка и незаписанные файлы в папке моделей'
git --no-optional-locks -C "$models" status --short --branch
echo 'Просмотр локального коммита — git show models/workstation:game/anatomy/design.gd'
echo 'Локальные правки в коммит не включены. Ничего не отправлено на GitHub.'
