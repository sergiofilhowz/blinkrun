#!/usr/bin/env python3
"""Which protocols Apple's public types conform to, and ours don't; and which class they are below.

    ios/tools/conforms.py SwiftUI                  each type of the module that we have, by the documentation of its own page
    ios/tools/conforms.py Foundation --only='/url' only the types with such a path

The pages say it at their end (`Conforms To`, `Inherits From`), with what a conformance asks for. Our compiler is asked about each in a
line of its own, so this needs packages/swift built (`kova build --release cmd/check`, or CHECK=<binary>). Pages are kept and asked for as
public.py does. What it can't ask is counted at the end: a conformance with a condition that the page tells in other words, and protocols
that we don't have, which public.py names.
"""
import concurrent.futures, glob, json, os, re, subprocess, sys, tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from public import KEPT, ROOT, SDK, fetch, page

# What the language gives by itself, or only says of a type how it is kept.
NONE = {"Copyable", "Escapable", "SendableMetatype", "BitwiseCopyable", "NSObjectProtocol", "Sendable", "ConvertibleFromCString"}

def text(parts): return "".join(t.get("text", t.get("code", "")) for t in parts)
def conditions(said):
    """`Element conforms to Hashable and Value conforms to A and B.` as a `where`; None if it says something else"""
    out, who = [], None
    for part in re.split(r", and |, | and ", said.strip().rstrip(".")):
        m = re.match(r"^([\w.]+) (conforms to|is|inherits) (.+)$", part)
        if m: who, how, what = m.groups()
        elif who and re.match(r"^[\w.]+$", part): what = part
        else: return None
        if not re.match(r"^[\w.<>\[\]? ]+$", what): return None
        if what not in ("Copyable", "Escapable"): out.append(f"{who}{' == ' if how == 'is' else ': '}{what}")
    return out

def main():
    args = [a for a in sys.argv[1:] if not a.startswith("-")]
    if len(args) != 1: sys.exit(__doc__)
    module, only = args[0], next((a[7:] for a in sys.argv[1:] if a.startswith("--only=")), "")
    index = os.path.join(KEPT, "index", module.lower() + ".json")
    if not fetch(f"/index/{module.lower()}", index): sys.exit(f"no index of {module}")
    types = {}
    def look(n):
        path = n.get("path") or ""
        if n.get("type") in ("struct", "class", "enum", "protocol") and not n.get("deprecated") and path.startswith(f"/documentation/{module.lower()}/") and re.search(only, path): types[path] = (n["type"], n["title"].split("<")[0])
        for k in n.get("children", []): look(k)
    for n in json.load(open(index))["interfaceLanguages"]["swift"]: look(n)
    with concurrent.futures.ThreadPoolExecutor(4) as x: list(x.map(lambda p: fetch(p + ".json", page(p)), types))
    asked, unsaid = [], 0
    for p, (kind, name) in sorted(types.items()):
        if not os.path.exists(page(p)): continue
        d = json.load(open(page(p)))
        systems = d["metadata"].get("platforms")
        phone = next((s for s in systems or [] if s["name"] == "iOS"), None)
        if systems and (phone is None or phone.get("deprecatedAt") or phone.get("deprecated") or phone.get("unavailable")): continue
        if phone and [int(n) for n in re.findall(r"\d+", phone.get("introducedAt", "0"))] > SDK: continue
        for s in d.get("relationshipsSections", []):
            if s.get("type") not in ("conformsTo", "inheritsFrom"): continue
            for i in s["identifiers"]:
                r = d["references"].get(i, {})
                what = r.get("title", "").split("<")[0]
                if not re.match(r"^[\w.]+$", what) or what in NONE: continue
                of = i.split("/documentation/")[-1].split("/")[0] if "/documentation/" in i else ""
                where = conditions(text(r.get("conformance", {}).get("constraints", [])) or "") if r.get("conformance", {}).get("constraints") else []
                if where is None: unsaid += 1; continue
                asked.append((p, name, kind, s["type"] == "inheritsFrom", of, what, where))
    check = os.environ.get("CHECK") or os.path.join(ROOT, "../packages/swift/kova-out/release/check")
    have = {m.lower(): m for d in ("modules", "lib") for m in os.listdir(f"{ROOT}/{d}") if os.path.isdir(f"{ROOT}/{d}/{m}")}
    with tempfile.TemporaryDirectory() as folder:
        file = os.path.join(folder, "asked.swift")
        with open(file, "w") as f:
            needs = [module] + sorted({have[a[4].lower()] for a in asked if a[4].lower() in have} - {module, "Swift"})
            print("; ".join(f"import {m}" for m in dict.fromkeys(["Foundation"] + needs)), file=f)
            for n, (p, name, kind, above, of, what, where) in enumerate(asked):
                given = f" where {', '.join(where)}" if where else ""
                test = f"let _: {what}.Type = Self.self" if above else f"func c<T: {what}>(_: T.Type) {{}}; c(Self.self)"
                print(f"extension {name}{given} {{ {'@MainActor ' if module in ('SwiftUI', 'UIKit') else ''}static func t{n}() {{ {test} }} }}", file=f)
        r = subprocess.run([check, f"--lib={ROOT}/lib", f"--lib={ROOT}/modules", file], capture_output=True, text=True)
        said = r.stdout + r.stderr
        if "problems" not in said or "no such module" in said: sys.exit(f"{check} (is it built as the compiler is now?): {said[:2000]}")
    found, odd = {}, {}
    for n, m in re.findall(r"asked\.swift:(\d+):\d+: (.*)", said):
        n = int(n) - 2
        if not 0 <= n < len(asked): continue
        (found if re.search(r"does not conform|requires that|cannot convert value of type|requires the types|inherit", m) else odd).setdefault(n, m)
    # A page may leave out on what it depends that an `Array` is a `DataProtocol`. So if ours is one under a condition, that is it.
    given = {}
    for d in ("modules", "lib"):
        for f in glob.glob(f"{ROOT}/{d}/**/*.swift", recursive=True):
            for name, ups in re.findall(r"^\s*(?:nonisolated |@\w+ )*extension\s+([\w.]+)\s*:\s*([^{\n]*?)\s+where\b", open(f).read(), re.M): given.setdefault(re.sub(r"^(Swift|Foundation|SwiftUI)\.", "", name), set()).update(re.findall(r"\w+", ups))
    by, hidden = {}, 0
    for n in sorted(found):
        p, name, _, above, _, what, where = asked[n]
        if not where and not above and what.split(".")[-1] in given.get(name, ()):
            hidden += 1
            if "--odd" in sys.argv: print(f"  ? {name}: {what}, here under a condition that the page doesn't tell")
            continue
        by.setdefault(name, []).append(("below " if above else "") + what + (f" where {', '.join(where)}" if where else ""))
    for name in sorted(by): print(f"{name}: {', '.join(by[name])}")
    lacks = {}
    for n in sorted(set(odd) - set(found)):
        lacks.setdefault(odd[n], []).append(f"{asked[n][1]}: {asked[n][5]}")
    if "--odd" in sys.argv:
        for m in sorted(lacks): print(f"  ? {m}: {', '.join(lacks[m][:6])}")
    print(f"{module}: {len(asked)} conformances of {len(types)} types, {len(found) - hidden} missing; {hidden} are here under a condition that the page leaves out, {len(set(odd) - set(found))} couldn't be asked as the type or the protocol isn't there (--odd), {unsaid} are told in other words")

if __name__ == "__main__": main()
