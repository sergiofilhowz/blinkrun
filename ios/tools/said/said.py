#!/usr/bin/env python3
"""What tests that fail are told with, beside what Xcode's results have for the same tests (`apple.txt`, from an iPhone's simulator).

    said.py [--ios FILE] [question...]

Each folder here is a question (ios/tools/ask) whose tests fail on purpose. Every test has to end as Apple's does, in the same words.
Where ours is known to differ, `differs.txt` has the name of the test and why, and a test named there that is the same is told too."""
import json
import os
import re
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, "..", "ask")]
sys.dont_write_bytecode = True
from project import Question, generate  # noqa: E402

ENDS = {"pass": "Passed", "fail": "Failed", "skipped": "Skipped"}


def clean(text):
    """Without what differs from one time to the next"""
    text = re.sub(r"(?m)^(/|…|Tests/)[^ :]*:\d+: ", "", text)
    return re.sub(r"0x[0-9a-f]+", "0x…", text).strip()


def theirs(path):
    """name → [how it ended, what was said]"""
    out, last = {}, None
    for line in open(path, encoding="utf-8"):
        line = line.rstrip("\n")
        m = re.match(r"(Expected Failure|Passed|Failed|Skipped) +(.*) [\d.]+ s$", line)
        if m:
            last = [m[1], []]
            out[m[2].split("/", 1)[1]] = last
        elif last:
            last[1].append(re.sub("^ {9}", "", line))
    return {name: (how, clean("\n".join(said))) for name, (how, said) in out.items()}


def ours(path, names):
    """The same of our results. Where a test or a suite has a name of its own, Xcode's results have that one."""
    out = {}
    for name, one in json.load(open(path, encoding="utf-8")).items():
        group, _, test = name.rpartition("/")
        shown = "/".join(x for x in (names.get(group, group.replace(".", "/")), names.get(name, test)) if x)
        if re.fullmatch(r"test\w*", test):
            shown += "()"
        how = ENDS.get(one["result"], one["result"])
        if how == "Passed" and one.get("expected failures"):
            how = "Expected Failure"
        said = one.get("said", "")
        # Why one was skipped isn't in Xcode's results.
        out[shown] = (how, "" if how == "Skipped" else clean(said))
    return out


def compare(folder, ios):
    """How many tests there are, and what is to be said of those that differ"""
    q = Question(folder)
    with tempfile.TemporaryDirectory(prefix="said-") as temp:
        root = os.path.join(temp, "project")
        generate([q], root, alone=True)
        env = dict(os.environ, BLINKRUN_NETWORK="off")
        r = subprocess.run([ios, "test", root, "--unit", "--offline", "-j", "4", "--output", temp + "/result"], env=env, cwd=temp,
                           stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=300)
        results = temp + "/result/results.json"
        if not os.path.exists(results):
            return 0, ["nothing came of it:", r.stdout.decode(errors="replace")[-2000:]]
        source = open(os.path.join(folder, "Tests.swift"), encoding="utf-8").read()
        mine = ours(results, shown_names(source))
    wanted = {name: one for name, one in theirs(os.path.join(folder, "apple.txt")).items() if not name.startswith("Q_")}
    known, at = {}, os.path.join(folder, "differs.txt")
    if os.path.exists(at):
        known = dict(line.rstrip("\n").split(": ", 1) for line in open(at, encoding="utf-8") if line.strip())
    out = []
    for name, (how, said) in wanted.items():
        if name not in mine:
            out.append("=== %s is missing here" % name)
        elif mine[name] != (how, said) and name not in known:
            out.append("=== %s" % name)
            for who, (h, s) in (("Apple's", (how, said)), ("ours", mine[name])):
                out.append("  %-8s %s%s" % (who, h, "".join("\n           " + line[:400] for line in s.split("\n")[:12] if line)))
        elif mine[name] == (how, said) and name in known:
            out.append("=== %s is the same now: take it out of differs.txt" % name)
    return len(wanted), out


def shown_names(source):
    """The names that `@Suite("…")` and `@Test("…")` give, by what we call the suite and the test"""
    out, suite = {}, ""
    for line in source.split("\n"):
        if not line.startswith(" "):
            suite = ""
        for m in re.finditer(r'(?:@Suite\("([^"]*)"[^{]*?)?\b(?:struct|class|enum|actor) (\w+)|(?:@Test\("([^"]*)"[^{]*?)?\bfunc (`[^`]*`|\w+)\(([^)]*)\)', line):
            if m[2] and not line.startswith(" "):
                suite = m[2]
            if m[1]:
                out[suite] = m[1]
            if m[4]:
                labels = "".join(p.split(":")[0].split()[0] + ":" for p in m[5].split(",") if p.strip())
                name = m[3] or (m[4].strip("`") if m[4][0] == "`" else None)
                if name:
                    out["/".join(x for x in (suite, "%s(%s)" % (m[4], labels)) if x)] = name
    return out


def main():
    args, ios = sys.argv[1:], os.path.join(HERE, "../../../packages/ios/kova-out/release/ios")
    if "--ios" in args:
        at = args.index("--ios")
        ios = args[at + 1]
        del args[at:at + 2]
    names = args or sorted(d for d in os.listdir(HERE) if os.path.exists(os.path.join(HERE, d, "apple.txt")))
    bad = count = 0
    for name in names:
        n, out = compare(os.path.join(HERE, name), os.path.abspath(ios))
        count += n
        if out:
            print("== " + name)
            print("\n".join(out))
        bad += sum(line.startswith("===") for line in out) if n else 1
    print("%d tests, %d differ" % (count, bad))
    sys.exit(1 if bad else 0)


main()
