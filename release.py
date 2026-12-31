"""Build the portable desktop ZIP, and optionally the developer archive."""
import argparse
import re
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parent
PROJECT = (ROOT / "game/project.godot").read_text(encoding="utf-8")
version = re.search(r'^config/version="(\d+\.\d+\.\d+(?:-[A-Za-z0-9.-]+)?)"$', PROJECT, re.M)
if not version:
    raise ValueError("Missing or invalid config/version in game/project.godot")
VERSION = version[1]
REVIEW = {"turntable.gd", "pose_contacts.gd", "workshop.gd", "grip_foes.gd", "grip_groups.gd"}
EXCLUDED = {".godot", ".git", "__pycache__", "runtime"}


def playable(path):
    if path.parts[0] != "game" or path.name in {"dccag-core", "dccag-core.exe"}:
        return False
    return not (path.stem.endswith(("_test", "_review")) or path.name in REVIEW)


def executable(path, windows):
    with path.open("rb") as stream:
        if not stream.read(4).startswith(b"MZ" if windows else b"\x7fELF"):
            raise ValueError(f"Wrong executable format for target: {path}")
    return path


def build(args, dev=False):
    windows = args.platform == "windows" and not dev
    suffix = ".exe" if windows else ""
    kind = "dev" if dev else f"{args.platform}-x86_64"
    folder = f"DCCAG-{VERSION}" if dev else f"DCCAG-{VERSION}-{args.platform}"
    name = ROOT.parent / f"DCCAG-Gates-{VERSION}-{kind}.zip"
    files = {}
    base = ROOT if dev else ROOT / "game"
    for src in sorted(base.rglob("*")):
        path = src.relative_to(ROOT)
        if EXCLUDED.intersection(path.parts) or path.suffix in (".blend1", ".pyc", ".zip"):
            continue
        if not src.is_file() or not (dev or playable(path)):
            continue
        if path.suffix == ".glb":
            with src.open("rb") as stream:
                if stream.read(4) != b"glTF":
                    raise RuntimeError(f"Missing Git LFS data for {path.name}")
        files[path.as_posix()] = src
    if not dev:
        launcher = "run.bat" if windows else "run.sh"
        core = "game/dccag-core" + suffix
        files[core] = executable(args.core or ROOT / core, windows)
        files[launcher] = ROOT / launcher
        files["PLAY.md"] = ROOT / "PLAY.md"
        files["LICENSE"] = ROOT / "source/LICENSE"
        if args.runtime:
            runtime = "godot" + suffix
            files["runtime/" + runtime] = executable(args.runtime / runtime, windows)
            for license_name in ("GODOT-LICENSE.txt", "GO-LICENSES.txt"):
                files["runtime/" + license_name] = args.runtime / license_name
    for src in files.values():
        if not src.is_file():
            raise FileNotFoundError(src)
    if not dev:
        # Literal Godot dependencies can be missing even when tests pass in the checkout.
        for path, src in files.items():
            if src.suffix not in {".gd", ".tscn", ".godot", ".gdshader", ".gdshaderinc", ".tres"}:
                continue
            for ref in re.findall(r"""res://([\w./-]+\.\w+)["']""", src.read_text(encoding="utf-8")):
                if ref == "dccag-core.exe" and not windows:
                    continue
                if "game/" + ref not in files:
                    raise FileNotFoundError(f"{path} requires res://{ref}")
    if args.check_only:
        print(f"{name.name}: {len(files)} files checked, no archive written")
        return
    temp = name.with_suffix(".zip.tmp")
    try:
        with ZipFile(temp, "w", compression=ZIP_DEFLATED, compresslevel=3) as archive:
            for path, src in files.items():
                archive.write(src, folder + "/" + path)
        with ZipFile(temp) as archive:
            bad = archive.testzip()
            if bad or len(archive.namelist()) != len(files):
                raise ValueError(f"Archive verification failed: {bad or name}")
        temp.replace(name)
    finally:
        temp.unlink(missing_ok=True)
    print(name, name.stat().st_size, flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--check-only", action="store_true", help="Validate inputs without writing a ZIP")
    parser.add_argument("--play-only", action="store_true")
    parser.add_argument("--platform", choices=("linux", "windows"), default="linux")
    parser.add_argument("--core", type=Path, help="Prebuilt game core for the target system")
    parser.add_argument("--runtime", type=Path, help="Directory with Godot and license files")
    options = parser.parse_args()
    if options.platform == "windows" and not options.runtime:
        parser.error("run.bat needs the Windows engine, specify --runtime")
    build(options)
    if not options.play_only:
        build(options, dev=True)
