"""compare_bodies.py <out>: what `check_bodies.sh` got: with the store and without, and beside Chromium."""
import collections, json, sys

out = sys.argv[1]


def load(way, name):
    try:
        return json.load(open(f"{out}/{way}/{name}.json"))
    except FileNotFoundError:
        return None


def flat(value, path=""):
    if isinstance(value, dict):
        for key, inner in value.items():
            yield from flat(inner, f"{path}/{key}")
    elif isinstance(value, list):
        for i, inner in enumerate(value):
            yield from flat(inner, f"{path}/{i}")
    else:
        yield path, value


def differences(a, b, shown=12):
    a, b = dict(flat(a)), dict(flat(b))
    wrong = [k for k in {**a, **b} if a.get(k, "nothing") != b.get(k, "nothing")]
    for k in wrong[:shown]:
        print(f"  {k}\n    {a.get(k, 'nothing')!r}\n    {b.get(k, 'nothing')!r}"[:600])
    return len(wrong), len({**a, **b})


on, off, chromium = (load(way, "seen") for way in ("on", "off", "chromium"))
wrong, all_of = differences(on, off)
print(f"with the store and without: {all_of - wrong} of {all_of} values the same")
for way in ("on", "off", "chromium"):
    asked = load(way, "asked")
    if asked:
        print(f"{way:9}", dict(collections.Counter(line.split()[0] for line in asked if line[0] != "-")))
strip = lambda way: sorted(" ".join(line.split()[1:3]) for line in load(way, "asked") if line[0] != "-")
print("the same requests:", strip("on") == strip("off"))
if chromium:
    wrong, all_of = differences(on, chromium, int(sys.argv[2]) if len(sys.argv) > 2 else 0)
    print(f"beside Chromium: {all_of - wrong} of {all_of} values the same")
sys.exit(on != off)
