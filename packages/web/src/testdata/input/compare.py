#!/usr/bin/env python3
"""Does the jobs of a file (see `tools/oracle/oracle.mjs`) in our engine and holds the answers against Chromium's.

    compare.py [--ask] [-v] [-n NAME] FILE.jsonl [...]

Chromium's answers stand beside the jobs in FILE.answers; `--ask` gets those that are missing or whose job changed. What isn't the same
is told line by line: `-` is Chromium's, `+` ours. `-v` shows the whole log of each job that differs, `-n` runs only jobs whose name
has NAME in it. Build first: `kova build --release cmd/act` in packages/web. `ORACLE` names another program to ask than
`tools/oracle/oracle.sh`, one that holds Chromium to a single core for instance.
"""
import difflib, hashlib, json, os, subprocess, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[4]


def key(job):
    return hashlib.sha1(json.dumps(job, sort_keys=True).encode()).hexdigest()[:12]


def ask(jobs):
    done = subprocess.run([os.environ.get("ORACLE") or ROOT / "tools/oracle/oracle.sh"], input="".join(json.dumps(j) + "\n" for j in jobs), capture_output=True, text=True, check=True)
    return [json.loads(line) for line in done.stdout.splitlines()]


def ours(jobs):
    program = next(p for p in (ROOT / "packages/web/kova-out/release/act", ROOT / "packages/web/kova-out/dev/act") if p.exists())
    out, left = [], list(jobs)
    while left:
        done = subprocess.run([program, ROOT / "tools/oracle/log.js", ROOT / "fonts"], input="".join(json.dumps(j) + "\n" for j in left), capture_output=True, text=True)
        lines = done.stdout.splitlines()
        out += [json.loads(line) for line in lines]
        left = left[len(lines):]
        if left:
            message = [l for l in done.stderr.splitlines() if l.strip()][:6]
            out.append({"steps": [], "log": [], "errors": ["DIED: " + " | ".join(message)]})
            left = left[1:]
    return out


def lines(answer):
    """What counts of an answer. `selectionchange` and `select` come at the browser's leisure: only that there was one is held."""
    out, late = [], set()
    for line in answer.get("log") or []:
        (late.add(line) if line.startswith(("selectionchange ", "select ")) else out.append(line))
    out += sorted(late)
    out += ["step " + json.dumps(s, ensure_ascii=False) for s in answer.get("steps") or [] if s is not None]
    if "eval" in answer:
        out.append("eval " + json.dumps(answer["eval"], ensure_ascii=False))
    return out + ["error " + e.split("\n")[0] for e in answer.get("errors") or []]


args = sys.argv[1:]
asks = "--ask" in args
loud = "-v" in args
only = args[args.index("-n") + 1] if "-n" in args else ""
files = [a for i, a in enumerate(args) if not a.startswith("-") and (i == 0 or args[i - 1] != "-n")]
good = total = 0
for name in files:
    path = Path(name)
    jobs = [json.loads(line) for line in path.read_text().splitlines() if line.strip()]
    store = path.with_suffix(".answers")
    known = {}
    if store.exists():
        for line in store.read_text().splitlines():
            entry = json.loads(line)
            known[entry["job"]] = entry["answer"]
    missing = [j for j in jobs if key(j) not in known]
    if missing and asks:
        for job, answer in zip(missing, ask(missing)):
            known[key(job)] = answer
        store.write_text("".join(json.dumps({"job": key(j), "answer": known[key(j)]}, ensure_ascii=False) + "\n" for j in jobs))
    jobs = [j for j in jobs if key(j) in known and only in j.get("name", "")]
    right = 0
    for job, answer in zip(jobs, ours(jobs)):
        theirs, mine = lines(known[key(job)]), lines(answer)
        if theirs == mine:
            right += 1
            continue
        print(f"== {path.stem}: {job.get('name') or job.get('html', '')[:120]}")
        if loud:
            print("\n".join(difflib.ndiff(theirs, mine)))
        else:
            print("\n".join(d for d in difflib.unified_diff(theirs, mine, lineterm="", n=1) if not d.startswith(("---", "+++"))))
    print(f"{path.stem}: {right} of {len(jobs)}")
    good += right
    total += len(jobs)
if len(files) > 1:
    print(f"all: {good} of {total}")
