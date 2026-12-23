# Разработка на Arch Linux

Для игры из исходников нужны Git LFS, Go 1.24 или новее и Godot 4.7.2. Для тестов нужен Python 3. Архивы [готовых сборок](https://github.com/JstexKU/dccag_3d/releases) уже содержат движок и ядро.

## Первая рабочая копия

Установите недостающие зависимости. В Arch обновление системы и установку пакетов можно выполнить вместе.

```bash
sudo pacman -Syu --needed git git-lfs github-cli go python godot
```

Команды ниже рассчитаны на пустую или ещё не созданную папку. Git остановится, если она уже содержит файлы. Скачиваем игровые модели отдельно от исходников Blender.

```bash
mkdir -p "$HOME/nvme"
GIT_LFS_SKIP_SMUDGE=1 gh repo clone JstexKU/dccag_3d "$HOME/nvme/DCCAG_CODEX" -- --branch feature/human-autopilot-0.51.1 --depth 1
```

В рабочей копии выполните следующие команды.

```bash
cd "$HOME/nvme/DCCAG_CODEX"
git lfs install --local
git lfs pull --include='game/*.glb'
git lfs ls-files --include='game/*.glb'
godot --version
go version
bash build.sh
bash run.sh
```

У десяти файлов GLB должна быть звёздочка. Для редактирования исходников Blender загрузите их отдельно через `git lfs pull --include='*.blend'`. Если в системе другая версия Godot, можно использовать официальный исполняемый файл Godot 4.7.2 для Linux, поместив его под именем `runtime/godot`. Локальная пересборка ядра может изменить отслеживаемый файл `game/dccag-core`, особенно при другой версии Go. Релиз собран с Go 1.24.13.

## Локальные проверки

```bash
cd "$HOME/nvme/DCCAG_CODEX"
(cd source && go test ./... && go vet ./...)
python3 -B campaign_test.py
bash run.sh --headless --script res://vigil_test.gd
python3 -B pilot_benchmark.py --jobs 4
```

Последняя команда сравнивает два автопилота с начала вылазки на одинаковом наборе из 32 зерён. Оба режима получают команду вызвать Чёрный звон у первого колокола. Подсчёт тактов начинается с вызова владыки. Зерно, на котором отряд вернулся раньше, отображается отдельно. Используются временные каталоги без профиля игрока.

Для более длинного прогона используйте `python3 -B pilot_benchmark.py --jobs 4 --count 200`. Число после `--jobs` задаёт количество параллельных процессов. Для проверки графики запустите `bash run.sh` без флага `--headless`. Сверьте название видеокарты в выводе Godot.

## Codex CLI

Запускайте `codex -C "$HOME/nvme/DCCAG_CODEX"` после локальной авторизации. В новом сеансе укажите задачу и попросите прочитать этот файл и PLAY.md. Вход в GitHub через gh и вход в Codex выполняются отдельно. Секреты и файлы авторизации в проект не входят.
