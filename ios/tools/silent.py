#!/usr/bin/env python3
"""What an app may set and nobody reads: the silent gaps of ios/modules and ios/lib/Foundation.

The rule is that what is missing says so (`unready`, exit code 86). A property that is stored and never read
again breaks it, and so does a modifier of SwiftUI that is kept under a name which nothing looks for, and a function
that has nothing in it and that nobody here calls. This finds them by their names, so it is a lower bound: a name
that stands anywhere else counts as read.

    ios/tools/silent.py [module...]     what is silent and has no reason written down; exit code 1 if there is any
    ios/tools/silent.py --all [...]     also what has one

Reasons are in ios/modules/SILENT.txt, a line each: `UIKit UITabBar.itemWidth: why a phone shows nothing of it`.
A `*` after the dot stands for all of a type. What a phone does show is either done or asked for with `unready`.
"""
import collections
import glob
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
REASONS = os.path.join(ROOT, "modules", "SILENT.txt")
OWNER = re.compile(r"(?:@[\w()., :]+ )*(?:open |public |final |nonisolated |indirect )*(class|struct|extension|enum|actor|protocol) ([\w.]+)")
STORED = re.compile(r"(?:open|public)((?: nonisolated| final| weak| unowned| override| static)*) var ([^{}\n]*)(\{.*)?")
# One that an app may write anew is called by somebody; and one of SwiftUI's that gives back what it is asked of does nothing.
EMPTY = re.compile(r"(?:^|[{;] *)[^/\"]*?\b(?:open|public)\b[^/\"]*?\bfunc (\w+)[(<].*\{ *(?:self)? *\}(?: *\})?$")
WORD = re.compile(r"[A-Za-z_][A-Za-z_0-9]*")


def sources():
    for folder in ("modules", "lib/Foundation"):
        for path in sorted(glob.glob(os.path.join(ROOT, folder, "**", "*.swift"), recursive=True)):
            with open(path, encoding="utf-8") as f:
                lines = [line for line in f.read().split("\n") if not line.lstrip().startswith("//")]
            module = os.path.relpath(path, os.path.join(ROOT, folder)).split(os.sep)[0]
            yield ("Foundation" if folder != "modules" else module), lines


def outside(text):
    """`text` without what stands in brackets, so that the commas left part one property from the next."""
    out, deep = [], 0
    for c in text:
        deep += c in "([<"
        if deep == 0:
            out.append(c)
        deep -= c in ")]>"
    return "".join(out)


def silent():
    every, found = list(sources()), []
    told = collections.Counter()
    for _, lines in every:
        for line in lines:
            told.update(WORD.findall(line))
    # What a modifier does by itself is a Doing, which nobody looks for by its name.
    does = set(re.findall(r"class (\w+)[^\n{]*: (?:\w+, )*Doing\b", "\n".join("\n".join(lines) for module, lines in every if module == "SwiftUI")))
    kept = collections.Counter()
    done = set()
    nothing = collections.defaultdict(list)
    for module, lines in every:
        owner = kind = None
        for line in lines:
            if m := OWNER.match(line):
                kind, owner = m[1], m[2]
            if kind != "protocol" and (m := EMPTY.search(line)) and "override" not in line:
                nothing[m[1]].append((module, owner if module != "SwiftUI" or "some View" not in line else "View"))
            if module == "SwiftUI":
                for one, other, first in re.findall(r'(?:(?:kept|attached)\("(\w+)"|look\("(\w+)",)(?:,? (?:\w+: )?(\w+))?', line):
                    name = one or other
                    kept[name] += 1
                    if first in does:
                        done.add(name)
            for how, names, body in STORED.findall(line) if kind in ("class", "struct", "actor") else []:
                # A block that only hears of a change still stores; any other computes.
                if "override" in how or "static" in how or body and not re.match(r"\{ *(didSet|willSet)\b", body):
                    continue
                for name in re.findall(r"(?:^|,)\s*(\w+)\s*(?=[:=,]|$)", outside(names)):
                    if told[name] == 1:
                        found.append((module, owner, name))
    # Doing.swift keeps the names that may stand in a row, a screen or a look: being in those lists is not being read.
    lists = collections.Counter()
    strings = collections.Counter()
    for module, lines in every:
        if module != "SwiftUI":
            continue
        text = "\n".join(lines)
        for block in re.findall(r"private let \w+: Set<String> = \[[^\n]*\](?=\n)|private let \w+: Set<String> = \[\n.*?\n\]", text, re.S):
            lists.update(re.findall(r'"(\w+)"', block))
        strings.update(re.findall(r'"(\w+)"', text))
    found += [("SwiftUI", "View", name) for name in sorted(kept) if name not in done and strings[name] <= kept[name] + lists[name]]
    found += [(module, owner, name + "()") for name, where in nothing.items() if told[name] <= len(where) for module, owner in dict.fromkeys(where)]
    return found


def reasons():
    out = {}
    if os.path.exists(REASONS):
        with open(REASONS, encoding="utf-8") as f:
            for line in f:
                if line.strip() and not line.startswith("#"):
                    what, _, why = line.partition(":")
                    out[what.strip()] = why.strip()
    return out


def main():
    words = sys.argv[1:]
    whole = "--all" in words
    only = [w for w in words if w != "--all"]
    why, used, left = reasons(), set(), 0
    by = collections.defaultdict(lambda: collections.defaultdict(list))
    for module, owner, name in silent():
        told = next((k for k in (f"{module} {owner}.{name}", f"{module} {owner}.*") if why.get(k)), None)
        used.add(told)
        if only and module not in only:
            continue
        if told is None:
            left += 1
        if told is None or whole:
            by[module][owner].append(name + (f" ({why[told]})" if told else ""))
    for module in sorted(by, key=lambda m: -sum(map(len, by[m].values()))):
        print(f"{module}: {sum(map(len, by[module].values()))}")
        for owner, names in by[module].items():
            print(f"    {owner}: {', '.join(names)}")
    old = [k for k in why if k not in used and (not only or k.split()[0] in only)]
    for k in old:
        print(f"no longer silent, take its line out: {k}")
    print(f"{left} silent without a reason")
    return 1 if left or old else 0


if __name__ == "__main__":
    sys.exit(main())
