"""Update the two local Linux test installations without touching their profiles."""
import argparse
import filecmp
import shutil
from pathlib import Path

from release import EXCLUDED, ROOT, VERSION


def sources(preview):
    files = {path.relative_to(ROOT): path for path in (ROOT / "game").rglob("*")
             if path.is_file() and not EXCLUDED.intersection(path.relative_to(ROOT).parts)
             and path.name != "dccag-core.exe"}
    for name in ("PLAY.md", "walk-city.sh", "run.sh"):
        files[Path(name)] = ROOT / name
    files[Path("LICENSE")] = ROOT / "source/LICENSE"
    extra = ROOT / "preview"
    if preview:
        files[Path("check_figures.py")] = ROOT / "check_figures.py"
        for path in extra.rglob("*"):
            key = path.relative_to(extra)
            if not path.is_file() or EXCLUDED.intersection(key.parts) or key.name == "ПРОГУЛКА.txt":
                continue
            if key in files and key != Path("run.sh"):
                raise ValueError(f"Preview cannot override {key}")
            files[key] = path
    else:
        files[Path("ПРОГУЛКА.txt")] = extra / "ПРОГУЛКА.txt"
    return files


def sync(folder, preview, check):
    if not (folder / "runtime/godot").is_file():
        raise FileNotFoundError(f"Expected an installed Linux build at {folder}")
    files = sources(preview)
    changed = 0
    for key, src in files.items():
        dest = folder / key
        if dest.is_file() and filecmp.cmp(src, dest, shallow=False) and (dest.stat().st_mode & 0o111) == (src.stat().st_mode & 0o111):
            continue
        changed += 1
        if check:
            print("Out of sync:", dest)
        else:
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(src, dest)
    print(f"{folder.name} {VERSION}: {len(files)} files, {changed} differences")
    return changed


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Compare without copying")
    args = parser.parse_args()
    base = ROOT.parent / "test-builds"
    count = sync(base / "DCCAG-city-walk-linux", False, args.check)
    count += sync(base / "DCCAG-race-preview-linux", True, args.check)
    if args.check and count:
        raise SystemExit(1)
