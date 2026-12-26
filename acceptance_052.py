"""Small cross-process checks for the 0.52 core. Only temporary slots are used."""
from contextlib import contextmanager
import argparse
import json
from pathlib import Path
import subprocess
import tempfile

CORE = Path(__file__).resolve().parent / "game" / "dccag-core"


VIEW = {
    "looks": [[2, 6, 3], [1, 5, 1], [3, 1, 4], [1, 9, 6], [1, 3, 2]],
    "reserve": {}, "slot": 1, "hour": 17, "speed": 1, "trading": False,
    "camp": 0, "hp": 0, "mp": 0, "count": 0, "auto": False,
}


@contextmanager
def session(executable, slot):
    with subprocess.Popen([executable.resolve(), "--campaign", slot], cwd=slot.parent,
                          stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                          text=True, encoding="utf-8") as process:
        def send(key):
            print(key, file=process.stdin, flush=True)
            data = process.stdout.readline()
            assert data, f"Core stopped on {key}"
            return json.loads(data)
        yield send


def until(send, state, check, limit=120):
    for _ in range(limit):
        if check(state):
            return state
        state = send("tick")
    raise AssertionError(f"Timed out on floor {state['floor']}, step {state['steps']}")


def save(send):
    assert send("save " + json.dumps(VIEW))["ok"]


def resume(send, state):
    loaded = send("resume")
    assert loaded["view"] == VIEW
    for key in ("seed", "steps", "floor", "town", "combat", "round", "manual",
                "waiting", "gold", "food", "x", "y", "rest", "grid"):
        assert state[key] == loaded[key], key
    assert state.get("beltTarget") == loaded.get("beltTarget")
    for old, new in zip(state["party"], loaded["party"], strict=True):
        for key in ("name", "roster", "hp", "mp", "stress", "potions", "active"):
            assert old[key] == new[key], key
    return loaded


def replay(core, slot, send, state, actions):
    save(send)
    with session(core, slot) as other:
        loaded = resume(other, state)
        for key in ("party", "sharedPotions", "camp", "promise", "beltTarget", "enemies"):
            assert loaded.get(key) == state.get(key), key
        for n, command in enumerate(actions):
            left, right = send(command), other(command)
            assert left == right, (n, command, [k for k in left if left[k] != right.get(k)])
        return left


def camp(core, origin, slot):
    with session(origin, slot) as send:
        send("new5")
        send("city")
        until(send, send("walk3"), lambda s: s["visit"])
        send("stock")
        send("stock")
        state = send("go")
        assert state["food"] == 2 and state["manual"]
        save(send)
    with session(core, slot) as send:
        state = resume(send, state)
        assert not send("c")["manualRest"]
        branch = state["crossing"]
        for _ in range((branch["length"] - 16) // 2):
            state = send("down" if branch["side"] > 0 else "up")
        for _ in range(10):
            if state["crossing"]["atFire"]:
                break
            state = send("right")
        state = send("c")
        assert state["manualRest"] and state["food"] == 1
        state = replay(core, slot, send, state, ["left", "right", "c"])
        assert not state["manualRest"] and state["food"] == 1
        assert send("metrics")["Rest"] == 8
    slot.write_bytes(b"broken test slot")
    with session(core, slot) as send:
        assert send("status")["backup"]
        assert send("resume")["food"] == 2
    print("PASS supplies, paid camp, reuse blocked, backup recovery")


def battle(core, origin, slot, reserve=False):
    with session(origin, slot) as send:
        send("new42")
        if reserve:
            send("city")
            shop = until(send, send("walk7"), lambda s: s["visit"])
            idx, offer = next((i, o) for i, o in enumerate(shop["orders"])
                              if o["name"].startswith("Резерв") and o["kind"] == "stress")
            bought = send(f"order:{idx}")
            assert bought["gold"] == shop["gold"] - offer["cost"]
            assert bought["sharedPotions"][0]["kind"] == "stress"
        state = send("go")
        if state["manual"]:
            state = send("m")
        until(send, state, lambda s: s["combat"])
        state = until(send, send("m"), lambda s: s["waiting"], 16)
        assert state["manual"] and state["combat"]
        if reserve:
            send("p")
            state = send("right")
            assert "beltTarget" in state and state["sharedPotions"]
        save(send)
    with session(core, slot) as send:
        state = resume(send, state)
        if reserve:
            assert 0 <= state["beltTarget"] < len(state["party"])
            active = next(h for h in state["party"] if h["active"])
            state = send(str(active["potions"] + 1))
            assert not state["sharedPotions"] and send("metrics")["Shared"] == 1
        else:
            assert all(not h["injury"] and not h["dead"] for h in state["party"])
        end = replay(core, slot, send, state, ["m"] + ["tick"] * 16)
        assert not end["manual"] and end["steps"] > state["steps"]
        assert send("metrics")["Battle"] > 0
    print("PASS manual combat, handover, deterministic replay, shared potion =", reserve)


def rescue_promise(core, slot):
    # Seed 2 has a rescue at the Black Bell and a separate relic vow on the next trip.
    with session(core, slot) as send:
        send("new2")
        until(send, send("go"), lambda s: s["vigil"]["stage"] == "bell", 160)
        state = until(send, send("bell black"), lambda s: not s["combat"])
        assert state["vigil"]["stage"] == "spoils"
        assert send("bell 3")["town"]
        send("continue")
        offer = send("go")
        talk = offer["tale"]
        assert talk["personal"] and "колокола" in talk["line1"]
        indices = sorted((talk["speaker"], talk["partner"]))
        state = replay(core, slot, send, offer, ["tale 1", "m"])
        assert state["promise"] and not state["manual"]
        save(send)
    with session(core, slot) as send:
        state = resume(send, state)
        for _ in range(160):
            state = send("tick")
            if state["memory"].startswith("Слово сдержано"):
                break
        journal = send("chronicle")
        assert sum(entry.startswith("Слово сдержано") for entry in journal["entries"]) == 1
        pair = next(b for b in journal["bonds"] if [b["left"], b["right"]] == indices)
        assert not any(pair["ready"]) and pair["rank"] == 2
    print("PASS Black Bell rescue, saved promise, automatic return guard")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--core", type=Path, default=CORE)
    parser.add_argument("--legacy", type=Path, help="Optional 0.51.1 core to generate older saves")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as directory:
        root = Path(directory)
        origin = args.legacy or args.core
        camp(args.core, origin, root / "camp")
        battle(args.core, origin, root / "fight")
        battle(args.core, args.core, root / "belt", reserve=True)
        rescue_promise(args.core, root / "pledge")


if __name__ == "__main__":
    main()
