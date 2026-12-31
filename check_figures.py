"""Compare the game's generated workshop samples with the newest complete GLB pairs."""
import argparse
import filecmp
import os
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parent
RACES = "human elf dwarf dragonkin demonkin beastman olongr".split()


def latest_pair(folder, race, per_sex=False):
    latest = [max((folder / race).glob(f"*/{race}_{sex}.glb"),
                  key=lambda p: p.stat().st_mtime_ns, default=None) for sex in "mf"]
    if None in latest or (not per_sex and latest[0].parent != latest[1].parent):
        raise ValueError(f"{race}: newest exports are incomplete or from different revisions")
    return latest


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("exports", type=Path, nargs="?", default=ROOT.parent / "DCCAG/Exports")
    parser.add_argument("--godot", default="godot", help="Use the same Godot build as the exporter")
    parser.add_argument("--latest-per-sex", action="store_true",
                        help="Allow separate export revisions for male and female figures")
    args = parser.parse_args()
    pairs = [latest_pair(args.exports, race, args.latest_per_sex) for race in RACES]
    with tempfile.TemporaryDirectory() as output:
        env = dict(os.environ, DCCAG_FIGURES=output, DCCAG_RACE="", DCCAG_SEX="", DCCAG_EAR="")
        subprocess.run([args.godot, "--headless", "--path", ROOT / "game",
                        "--script", "res://anatomy/export_review.gd", "--quit-after", "1"],
                       env=env, check=True, stdout=subprocess.DEVNULL)
        failed = []
        for pair in pairs:
            for ref in pair:
                if not filecmp.cmp(ref, Path(output) / ref.name, shallow=False):
                    failed.append(ref.name)
            for revision in dict.fromkeys(ref.parent for ref in pair):
                print(revision.relative_to(args.exports))
        if failed:
            raise SystemExit("Different GLB files: " + ", ".join(failed))
        print("PASS: 14 identical GLB files")


if __name__ == "__main__":
    main()
