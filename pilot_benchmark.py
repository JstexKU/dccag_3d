"""Run paired Black Bell expeditions on local CPU cores, without a player profile."""
import argparse
from collections import Counter
from concurrent.futures import ProcessPoolExecutor
import json
import os
from pathlib import Path
import subprocess
import tempfile

CORE = Path(__file__).resolve().parent / "game" / ("dccag-core.exe" if os.name == "nt" else "dccag-core")
DEFAULT = [42, 71, 999, *range(1, 30)]


def simulate(seed, instinct):
    with tempfile.TemporaryDirectory() as work, subprocess.Popen(
        [str(CORE)], cwd=work, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
        text=True, encoding="utf-8", env=dict(os.environ, GOMAXPROCS="1")
    ) as proc:
        def send(command):
            print(command, file=proc.stdin, flush=True)
            data = proc.stdout.readline()
            if not data:
                raise RuntimeError(f"Core stopped on seed {seed}, command {command}")
            return json.loads(data)

        send(f"new{seed}")
        if send(f"pilot instinct {instinct}").get("instinct") != bool(instinct):
            raise RuntimeError("Rebuild the 0.51.1 core first with bash build.sh")
        state = send("go")
        for _ in range(310):
            if state["vigil"]["stage"] == "bell" or state["town"] or state["dead"]:
                break
            state = send("tick")
        before = send("metrics")
        result = Counter(march=before["March"], early_battle=before["Battle"],
                         rest=before["Rest"], early_deaths=before["Deaths"])
        if state["vigil"]["stage"] != "bell":
            result["skipped"] = 1
            return result
        state = send("bell black")
        if not state["combat"] or not state["enemies"][0].get("black"):
            raise RuntimeError(f"Black Bell was not triggered on seed {seed}")
        result["entered"] = 1
        for _ in range(300):
            if not state["combat"]:
                break
            state = send("tick")
            result["ticks"] += 1
            for event in state.get("events") or []:
                if event["Kind"] in {"rescue", "sunder", "blast", "shatter"}:
                    result[event["Kind"]] += 1
        after = send("metrics")
        for key in ("Battle", "Skills", "SkillMP", "Deaths", "Healing", "Mana", "Calming", "Shared"):
            result[key] = after[key] - before[key]
        result["unfinished"] += int(state["combat"])
        result["won"] += int(state["vigil"]["stage"] == "spoils")
        result["flawless"] += int(state["vigil"]["etched"])
        return result


def compare(seed):
    return [simulate(seed, mode) for mode in (0, 1)]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    cpus = len(os.sched_getaffinity(0)) if hasattr(os, "sched_getaffinity") else os.cpu_count() or 1
    parser.add_argument("--jobs", type=int, default=min(4, cpus), help="parallel workers")
    parser.add_argument("--count", type=int, help="use consecutive seeds starting at 1 instead of the reference 32")
    args = parser.parse_args()
    if args.jobs < 1 or (args.count is not None and args.count < 1):
        parser.error("jobs and count must be positive")
    seeds = DEFAULT if args.count is None else range(1, args.count + 1)
    totals = [Counter(), Counter()]
    with ProcessPoolExecutor(max_workers=min(args.jobs, len(seeds))) as pool:
        for seed, pair in zip(seeds, pool.map(compare, seeds)):
            for mode, result in enumerate(pair):
                totals[mode].update(result)
            if pair[0]["flawless"] != pair[1]["flawless"]:
                print(f"Зерно {seed} · победа без падений {pair[0]['flawless']} → {pair[1]['flawless']}", flush=True)
    for label, data in zip(("Классический", "Живой отряд"), totals):
        print(f"{label} · зерён {len(seeds)} · боёв {data['entered']} · побед {data['won']} · "
              f"без падений {data['flawless']} · отводов {data['rescue']} · тактов боя {data['ticks']} · "
              f"без колокола {data['skipped']} · не завершено {data['unfinished']}")
        print(f"  До колокола или выхода · путь {data['march']} · бои {data['early_battle']} · "
              f"отдых {data['rest']} · погибло {data['early_deaths']}")
        print(f"  У колокола · боевых ходов {data['Battle']} · навыков {data['Skills']} за {data['SkillMP']} MP · "
              f"погибло {data['Deaths']} · зелья HP/MP/стресс {data['Healing']}/{data['Mana']}/{data['Calming']} "
              f"· из резерва {data['Shared']}")
    if any(t["unfinished"] or not t["entered"] for t in totals):
        raise SystemExit(1)


if __name__ == "__main__":
    main()
