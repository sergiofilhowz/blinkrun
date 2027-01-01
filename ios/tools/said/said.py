#!/usr/bin/env python3
"""What tests that fail are told with, beside what Xcode's results have for the same tests (`apple.txt`, from an iPhone's simulator).

    said.py [--ios FILE] [question...]

Each folder here is a question (ios/tools/ask) whose tests fail on purpose. Every test has to end as Apple's does, in the same words.
Where ours is known to differ, `differs.txt` has the name of the test and why, and a test named there that is the same is told too.

A folder with `printed.txt` instead is about the lines that such tests print, one after the other, with those of XCTest itself among them.
It has them as `printed` below leaves them: without times, places in memory and the frames of a stack.

A folder with `steps.txt` and a whole `Project/` is about tests of an app's interface: what they print, and the steps that XCUITest tells of,
as `steps` below leaves them. It has only those that are the same."""
import difflib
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


def printed(lines):
    """name → what was printed from when the test began until it was over, without what differs from one time to the next"""
    out, now = {}, None
    for line in lines:
        m = re.search(r"Test Case '-\[\w+\.(\w+) (\w+)\]' started", line)
        if m and now is None:
            now = m[1] + "/" + m[2]
            out[now] = []
            continue
        if now is None:
            continue
        over = re.match(r"Test Case '-\[\w+\.%s\]' (passed|failed|skipped)" % now.replace("/", " "), line)
        for what, to in ((r"(/\S*?)?\bTests\.swift:", "Tests.swift:"), (r"\b(one|Q_\w+)\.(?=[A-Z])", "M."), (r" \(\d+\.\d+ seconds\)\.?", ""), (r"0x[0-9a-f]+", "0x…"),
                         (r"20\d\d-\d\d-\d\d \d\d:\d\d:\d\d(\.\d+)?", "DATE"), (r"(Test Suite .*) at .*", r"\1"), (r"in \d+\.\d+ \(\d+\.\d+\) seconds", "in"),
                         (r"average: [\d.]+, relative standard deviation: [\d.]+%, values: \[[\d., ]+\]", "average"), (r"(after|at|in tenths) \d+$", r"\1 N")):
            line = re.sub(what, to, line)
        if over or line and not re.match(r"\t?\d+ |\($|\)$|\*\*\* First throw|libc\+\+abi", line):
            out[now].append(line)
        if over:
            now = None
    return out


# Steps that stand where the one before them does, however deep that is, and those that tell of how Apple's goes about a look at the app.
FLAT = re.compile(r'(Start Test|Set Up|Tear Down|".*" Alert from|Alert from|Invoking (?!UI inter)|Confirmed succ|Default interr|Added attach|Checking for reports)')
INNER = re.compile(r"(Interface orientation changed|Collecting debug information|Requesting snapshot|Capturing element debug|Find: |Checking existence of `Button \(Elements matching predicate .user|Terminate )")
RUNNER = re.compile(r"^(20\d\d-\d\d-\d\d \S+ xcodebuild|objc\[|20\d\d-\d\d-\d\d \d\d:\d\d:\d\d\.\d+.*\[\d+:\d+\])")


def steps(lines):
    """The same of a test of the interface, with its steps from the outermost one on"""
    out, now = {}, None
    for line in lines:
        m = re.search(r"Test Case '-\[\w+\.(\w+) (\w+)\]' started", line)
        if m:
            name, n = m[1] + "/" + m[2], 1
            now = name
            while now in out:
                n += 1
                now = "%s#%d" % (name, n)
            out[now] = []
            continue
        if now is None or RUNNER.match(line):
            continue
        over = re.match(r"Test Case '-\[\w+\.%s\]' (passed|failed|skipped)" % now.split("#")[0].replace("/", " "), line)
        for what, to in ((r"^(\s+)t =\s+[\d.]+s ", r"\1t "), (r"(?:Project)?/\S*/(\w+\.swift)", r"\1"), (r" \(\d+\.\d+ seconds\)\.?", ""), (r"0x[0-9a-f]+", "0x…"),
                         (r"(pid: |dev\.blinkrun\.probe:)\d+", r"\1N"), (r"20\d\d-\d\d-\d\d \d\d:\d\d:\d\d(\.\d+)?", "DATE"), (r"(windowContextID: )\d+", r"\1N"),
                         (r"average: [\d.]+, relative standard deviation: [\d.]+%, values: \[[\d., ]+\]", "average"), (r"(took|after) \d+\.\d+", r"\1 N"),
                         (r', "kXCTAttachmentLegacySnapshot com\.apple\.dt\.xctest\.element-snapshot"', ""), (r"\{\{[-\d.]+, [-\d.]+\}, \{[-\d.]+, [-\d.]+\}\}", "{{}}")):
            line = re.sub(what, to, line)
        if line.strip() or over:
            out[now].append(line)
        if over:
            now = None
    for name, all_ in out.items():
        found = [line.startswith("    ") and re.match(r"    t ( *)(.*)", line) for line in all_]
        least = min((len(m[1]) for m in found if m and not FLAT.match(m[2])), default=0)
        out[name] = [line if not m else "    t " + ("" if FLAT.match(m[2]) else " " * (len(m[1]) - least)) + m[2] for line, m in zip(all_, found) if not m or not INNER.match(m[2])]
    return out


def compare(folder, ios):
    """How many tests there are, and what is to be said of those that differ"""
    lines, read = os.path.join(folder, "printed.txt"), printed
    if not os.path.exists(lines):
        lines, read = os.path.join(folder, "steps.txt"), steps
    wanted = None
    if os.path.exists(lines):
        wanted = {part.split("\n", 1)[0]: part.split("\n")[1:] for part in open(lines, encoding="utf-8").read().rstrip("\n")[4:].split("\n### ")}
    q = Question(folder)
    with tempfile.TemporaryDirectory(prefix="said-") as temp:
        root, which = os.path.join(temp, "project"), ["--unit"]
        if wanted is not None and read is steps:
            root, which = os.path.join(folder, "Project"), ["--ui"] + sorted({name.split("#")[0] for name in wanted})
        else:
            generate([q], root, alone=True)
        env = dict(os.environ, BLINKRUN_NETWORK="off")
        r = subprocess.run([ios, "test", root] + which + ["--offline", "-j", "4", "--output", temp + "/result"] + ["--printed"] * (wanted is not None), env=env, cwd=temp,
                           stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=300)
        results = temp + "/result/results.json"
        if not os.path.exists(results):
            return 0, ["nothing came of it:", r.stdout.decode(errors="replace")[-2000:]]
        if wanted is not None:
            mine = {}
            for one in json.load(open(results, encoding="utf-8")).values():
                mine.update(read(one.get("printed", "").split("\n")))
        else:
            source = open(os.path.join(folder, "Tests.swift"), encoding="utf-8").read()
            mine = ours(results, shown_names(source))
            wanted = {name: one for name, one in theirs(os.path.join(folder, "apple.txt")).items() if not name.startswith("Q_")}
    known, at = {}, os.path.join(folder, "differs.txt")
    if os.path.exists(at):
        known = dict(line.rstrip("\n").split(": ", 1) for line in open(at, encoding="utf-8") if line.strip())
    out = []
    for name, one in wanted.items():
        if name not in mine:
            if name not in known:
                out.append("=== %s is missing here" % name)
        elif mine[name] == one:
            if name in known:
                out.append("=== %s is the same now: take it out of differs.txt" % name)
        elif name in known:
            pass
        elif isinstance(one, list):
            out.append("=== %s (- Apple's, + ours)" % name)
            out += ["  " + line[:400] for line in difflib.unified_diff(one, mine[name], lineterm="", n=0) if not line.startswith(("---", "+++", "@@"))]
        else:
            how, said = one
            out.append("=== %s" % name)
            for who, (h, s) in (("Apple's", (how, said)), ("ours", mine[name])):
                out.append("  %-8s %s%s" % (who, h, "".join("\n           " + line[:400] for line in s.split("\n")[:12] if line)))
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
    names = args or sorted(d for d in os.listdir(HERE) if any(os.path.exists(os.path.join(HERE, d, f)) for f in ("apple.txt", "printed.txt", "steps.txt")))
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
