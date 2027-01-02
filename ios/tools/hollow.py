#!/usr/bin/env python3
"""Finds the tests that pass and are no proof: they looked at less than they say.

    BLINKRUN_IOS_CHECKS=/path/list blinkrun ios test <project> …
    python3 -I ios/tools/hollow.py /path/list <folder with the sources>

The list has a line for each test that ran, with how many conditions it looked at and its seconds. That is held against what is written
in the test:

  compares  it has a helper that only says what differs (`assertSnapshot` and the like): nothing counts such a one, so that one has to be
            seen failing once
  nothing   conditions are written in it and it looked at none
  branch    those that it looked at none of are all written inside of something: a `catch` that wasn't come to, a closure that wasn't called
  fewer     it looked at fewer than are written outside of any `if`, `guard`, `switch`, `for` and closure
  waits     it is written to wait for longer than it took
  silent    nothing is written in it that could fail: a crash would be all
"""
import collections, pathlib, re, sys

CONDITION = re.compile(r"\bXCT(?:Assert(?:True|False|Nil|NotNil|Equal|NotEqual|Identical|NotIdentical|GreaterThan|GreaterThanOrEqual|LessThan|LessThanOrEqual"
                       r"|ThrowsError|NoThrow)?|Unwrap)\b|#(?:expect|require)\b|(?<!\.)\b(?:wait|fulfillment)\((?:for|of):\s*\[|\bconfirmation\(")
HELPER = re.compile(r"\b(?:XCTAssert(?!(?:True|False|Nil|NotNil|Equal|NotEqual|Identical|NotIdentical|GreaterThan|GreaterThanOrEqual|LessThan|LessThanOrEqual|ThrowsError|NoThrow)?\b)\w+|assert\w*Snapshots?\w*|verifySnapshot|FBSnapshotVerify\w+|expectNoDifference|assertInline\w+|assert[A-Z]\w*|expect[A-Z]\w*|verify[A-Z]\w*)\s*\(")
PICTURE = re.compile(r"\bassert\w*Snapshots?\w*|\bverifySnapshot|\bFBSnapshotVerify\w+|\.image\(|CIAreaMaximum|pngData\(\)|dataProvider|perceptual", re.I)
WAIT = re.compile(r"\b(?:sleep\(|Thread\.sleep\(forTimeInterval:\s*|sleep\(for:\s*\.seconds\()([\d.]+)\)")
TYPE = re.compile(r"\b(?:class|struct|extension|actor|enum)\s+(?!func\b|var\b|let\b)([\w.]+)[^{};]*?\{")
TEST = re.compile(r"(@Test\b[^\n]*(?:\n\s*(?:@|\.|\)|arguments)[^\n]*)*\s*)?\bfunc\s+(`[^`]+`|\w+)\s*(?:<[^>{]*>)?\(")


def plain(text):
    """The source without what its comments and texts say, each as long as before."""
    # What is for another system isn't compiled.
    text = re.sub(r"(?ms)^[ \t]*#if\b[^\n]*(?:os\((?:macOS|Linux|Windows|Android|WASI)|canImport\((?:AppKit|Glibc|WinSDK))[^\n]*\n.*?^[ \t]*#(?:else|endif)", lambda m: re.sub(r"[^\n]", " ", m.group(0)), text)

    def blank(m):
        return re.sub(r"[^\n]", " ", m.group(0)) if m.group(0)[0] == "/" else '"' + re.sub(r"[^\n]", " ", m.group(0)[1:-1]) + '"'
    return re.sub(r'//[^\n]*|/\*.*?\*/|"""(?:.*?)"""|"(?:\\.|[^"\\\n])*"', blank, text, flags=re.S)


def body(text, at):
    """What is between the braces of a function that begins at `at`, and that without what may be left out or done later."""
    depth, i = 0, at
    while i < len(text) and not (text[i] == "{" and depth == 0):
        depth += {"(": 1, ")": -1}.get(text[i], 0)
        if text[i] == "}" or text.startswith("\n\n", i):
            return None
        i += 1
    first, depth, always = i, 0, []
    while i < len(text):
        c = text[i]
        depth += c == "{"
        if depth == 1:
            always.append(c)
        depth -= c == "}"
        if depth == 0:
            return text[first:i], "".join(always)
        i += 1
    return None


def holders(text):
    """Where the body of each type begins and ends, with its name"""
    opened, found, named = [], [], {m.end() - 1: m.group(1).split(".")[-1] for m in TYPE.finditer(text)}
    for m in re.finditer(r"[{}]", text):
        if m.group(0) == "{":
            opened.append(m.start())
        elif opened:
            first = opened.pop()
            if first in named:
                found.append((first, m.start(), named[first]))
    return found


def tests(folder):
    found = collections.defaultdict(list)
    for f in pathlib.Path(folder).rglob("*.swift"):
        if "/.build/" in str(f) or not f.is_file():
            continue
        text = plain(f.read_text(errors="replace"))
        if "XCTest" not in text and "Testing" not in text:
            continue
        types = holders(text)
        for m in TEST.finditer(text):
            name = m.group(2).strip("`")
            if m.group(1) or name.startswith("test"):
                b = body(text, m.end() - 1)
                if b:
                    around = [t for t in types if t[0] < m.start() < t[1]]
                    found[name].append((max(around)[2] if around else "", f, text.count("\n", 0, m.start()) + 1, *b))
    return found


def main():
    written = tests(sys.argv[2])
    counts, lines, unknown = collections.Counter(), collections.defaultdict(list), 0
    for line in open(sys.argv[1]):
        n, took, how, module, name = line.rstrip("\n").split("\t")
        counts[how] += 1
        if how != "passed":
            continue
        words = re.findall(r"\w+", name.split("(")[0])
        all_ = written.get(words[-1], []) if words else []
        # One that a class has from the one above it is found if only one has it.
        ours = [t for t in all_ if t[0] == (words[-2] if len(words) > 1 else "")] or (all_ if len(all_) == 1 else [])
        if not ours:
            unknown += 1
            if n == "0":
                lines["unknown"].append((name, n, took, ""))
            continue
        _, file, at, whole, always = ours[0]
        say = (name, n, took, f"{file.relative_to(sys.argv[2])}:{at}")
        wanted, sure = len(CONDITION.findall(whole)), len(CONDITION.findall(always))
        if HELPER.search(whole) and int(n) <= sure:
            lines["compares pictures" if PICTURE.search(whole) else "compares"].append(say)
        elif wanted and n == "0":
            lines["nothing" if sure else "branch"].append(say)
        elif int(n) < sure:
            lines["fewer"].append((*say[:3], f"{say[3]} ({sure} written)"))
        elif n == "0":
            lines["silent"].append(say)
        longest = sum(float(x) for x in WAIT.findall(always))
        if longest > float(took) + 0.01:
            lines["waits"].append((*say[:3], f"{say[3]} ({longest} s written)"))
    print(", ".join(f"{v} {k}" for k, v in counts.items()) + f"; {unknown} that pass weren't found in the sources")
    for kind, all_ in sorted(lines.items()):
        print(f"\n{kind}: {len(all_)}")
        for name, n, took, where in all_ if "-v" in sys.argv else all_[:25]:
            print(f"  {n:>4} in {took} s  {name}  {where}")


main()
