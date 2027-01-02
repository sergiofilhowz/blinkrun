#!/usr/bin/env python3
"""Whether each of Apple's public functions, inits and variables can be called here as its documentation declares it.

    ios/tools/calls.py SwiftUI                 what can't be, by the type it belongs to, and what our compiler says of it
    ios/tools/calls.py SwiftUI --only=regex    only what has such a path
    ios/tools/calls.py SwiftUI --names         also what is missing altogether (public.py counts that), and what speaks of a missing type
    ios/tools/calls.py SwiftUI --fetch         only gets the pages

For each declaration a function is written that is given just what the documentation says, by type and constraint, and calls it: once with
every argument, and once more without those that have a value of their own. What comes back has to be of the type that is told. So this finds what
public.py can't: an overload that isn't there beside one that is, an argument of another type, a closure that has to escape here and doesn't there, a
default that we haven't, something of the main actor that is anybody's on a phone. (Several declarations may share a page: each is asked for.)

It needs packages/swift built for release (or CHECK=<binary>). Pages are kept where public.py keeps them, and nothing of them goes into the repository.
What is deprecated, or isn't for iOS, or is newer than the system that is imitated here, is left out (--old: only what is deprecated).
"""
import collections, concurrent.futures, glob, json, os, re, subprocess, sys, tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import public
from public import ROOT, KEPT, SDK, fetch, page

OPEN, SHUT = "([{<", ")]}>"
def closes(s, i):
    """Where the bracket that opens at `i` closes"""
    d = 0
    while i < len(s):
        if s[i] == '"': i = s.index('"', i + 1)
        elif s[i] in OPEN: d += 1
        elif s[i] in SHUT and not (s[i] == ">" and s[i - 1] == "-"):
            d -= 1
            if d == 0: return i
        i += 1
    raise ValueError(s)
def parts(s, by=","):
    out, last, i = [], 0, 0
    while i < len(s):
        if s[i] in OPEN or s[i] == '"': i = closes(s, i) if s[i] != '"' else s.index('"', i + 1)
        elif s[i] == by: out.append(s[last:i]); last = i + 1
        i += 1
    return [x.strip() for x in out + [s[last:]] if x.strip()]
def find(s, what):
    """Where `what` is outside of all brackets"""
    i = 0
    while i < len(s):
        if s.startswith(what, i): return i
        if s[i] in OPEN: i = closes(s, i)
        i += 1
    return -1

class Said:
    """A declaration, taken to pieces"""
    def __init__(d, s):
        s = " ".join(s.split())
        d.whole, d.words = s, set()
        while True:
            m = re.match(r"@[\w.]+", s)
            if m:
                s = s[m.end():]
                if s.startswith("("): s = s[closes(s, 0) + 1:]
                d.words.add(m[0]); s = s.strip(); continue
            m = re.match(r"(static|class|mutating|nonmutating|nonisolated|convenience|required|override|final|open|public|optional|dynamic|weak|unowned|indirect|lazy|distributed|prefix|postfix|infix|package|isolated|consuming|borrowing|__consuming)\b(\([\w ]*\))? (?=\S)", s)
            if not m: break
            d.words.add(m[1]); s = s[m.end():]
        m = re.match(r"(func|init|var|let|case|subscript)\b ?", s)
        if not m: raise ValueError("no such thing")
        d.kind, s = m[1], s[m.end():]
        d.failable = False
        if d.kind == "init":
            d.name = "init"
            if s[:1] in "?!": d.failable, s = True, s[1:]
        elif d.kind == "subscript": d.name = "subscript"
        elif d.kind == "func" and not re.match(r"[\w`]", s): m = re.match(r"[^\s(<]+|<[^\s(]*", s); d.name, s = m[0], s[m.end():]
        else: m = re.match(r"`?\w+`?", s); d.name, s = m[0], s[m.end():]
        s = s.strip()
        d.generics, d.args, d.effects, d.result, d.where, d.sets = [], [], "", None, [], False
        if d.kind in ("var", "let"):
            k = find(s, "{")
            d.sets = d.kind == "var" and (k < 0 or " set" in s[k:])
            if k >= 0:
                d.effects = " ".join(w for w in ("async", "throws") if w in s[k:]); s = s[:k]
            d.result = s.lstrip(": ").strip()
            k = find(d.result, " = ")
            if k >= 0: d.result = d.result[:k]
            return
        if s.startswith("<"): k = closes(s, 0); d.generics, s = parts(s[1:k]), s[k + 1:].strip()
        if s.startswith("("): k = closes(s, 0); d.args, s = [d.arg(a) for a in parts(s[1:k])], s[k + 1:].strip()
        if d.kind == "subscript":
            k = find(s, "{")
            d.sets = k < 0 or " set" in s[k:]
            if k >= 0: s = s[:k].strip()
        k = find(s, "where ")
        if k >= 0: d.where, s = parts(s[k + 6:]), s[:k].strip()
        k = find(s, "->")
        if k >= 0: d.result, s = s[k + 2:].strip(), s[:k].strip()
        d.effects = s.replace("rethrows", "throws")
    def arg(d, a):
        """(its label, its type, the value of its own, if it has one, whether it is built of views)"""
        built = (m := re.match(r"(@\w+ )*@(ContentBuilder|TableColumnBuilder<\w+, (\w+)>)", a)) and (m[3] or True)
        while a.startswith("@"):
            m = re.match(r"@[\w.]+", a); a = a[m.end():]
            if a.startswith("<"): a = a[closes(a, 0) + 1:]
            if a.startswith("("): a = a[closes(a, 0) + 1:]
            a = a.strip()
        k = find(a, ":")
        label = None
        if k >= 0 and re.fullmatch(r"(`?\w+`?)( `?\w+`?)?", a[:k].strip()):
            # (Of a subscript, one name is no label.)
            label, a = a[:k].split()[0] if d.kind != "subscript" or " " in a[:k].strip() else None, a[k + 1:].strip()
        elif d.kind != "case": raise ValueError("an argument without a name")
        if label == "_": label = None
        k = find(a, " = ")
        own = a[k + 3:].strip() if k >= 0 else None
        if k >= 0: a = a[:k]
        return label, a.strip(), own, built

def given(a, n):
    """How it is written as a parameter of ours, and what is passed on"""
    t = a[1]
    if t.startswith("repeat "): return f"a{n}: {t}", f"repeat each a{n}"
    if t.endswith("..."): return f"a{n}: {t[:-3]}", f"a{n}"
    if re.search(r"@autoclosure", t): return f"a{n}: {t}", f"a{n}()"
    if t.startswith("inout "): return f"a{n}: {t}", f"&a{n}"
    return f"a{n}: {t}", f"a{n}"

def told(d, module):
    """The constraints of the extension that it stands in, which its declaration doesn't show"""
    out, c = [], d["metadata"].get("conformance", {}).get("constraints", [])
    for i in range(1, len(c) - 1):
        if c[i].get("type") == "text" and "code" in c[i - 1] and "code" in c[i + 1]:
            t = c[i]["text"].strip()
            # (Inside of it, a parameter goes by the name of the type that it is.)
            to = re.sub(rf"(?<![\w.]){re.escape(c[i - 1]['code'])}<", f"{module}.{c[i - 1]['code']}<", c[i + 1]["code"])
            if t in ("conforms to", "inherits"): out.append(f"{c[i - 1]['code']}: {c[i + 1]['code']}")
            elif t == "is": out.append(f"{c[i - 1]['code']} == {to}")
    return out

def asks(owner, kind, said, more, module):
    """The lines that call it"""
    isStatic = bool(said.words & {"static", "class"})
    me = "Self" if kind in ("protocol", "struct", "enum") else owner
    free = owner == ""
    lines = []
    alone = "nonisolated " if "nonisolated" in said.words else "@MainActor "
    # What a delegate may leave out is there or not: taken, not called.
    if "optional" in said.words and said.kind in ("func", "var"):
        if said.kind == "var": line = f"let _: ({said.result})? = me.{said.name}"
        else:
            labels = "".join((a[0] or "_") + ":" for a in said.args)
            does = "".join(f" {w}" for w in ("async", "throws") if w in said.effects)
            line = f"let _: (({', '.join(a[1] for a in said.args)}){does} -> {said.result or 'Void'})? = me.{said.name}" + (f"({labels})" if labels else "")
        return [f"extension {owner} {{ {alone}func t_() {{ let me = self; {line} }} }}"]
    calls = [said.args]
    if any(a[2] for a in said.args):
        left = [a for a in said.args if not a[2]]
        speaks = " ".join([a[1] for a in left] + [said.result or ""])
        # (Without labels, what is given is for the first ones; and of a type that only says what it has in it, nobody knows which it is.)
        bare = [i for i, a in enumerate(said.args) if a[0] is None]
        moved = any(said.args[i][2] and any(not said.args[j][2] for j in bare if j > i) for i in bare)
        hidden = any((n := re.match(r"(?:each )?(\w+)", g)[1]) and re.search(rf"\b{n}\.", speaks) and not re.search(rf"\b{n}\b(?!\.)", speaks) for g in said.generics)
        if not moved and not hidden: calls.append(left)
    # What a builder of views is to make is a view: the declaration leaves that to the builder.
    sorts = [f"{m[1]}.TableColumnSortComparator == {a[3]}" for a in said.args if isinstance(a[3], str) and (m := re.search(r"-> (\w+)$", a[1]))]
    made = [m[1] for a in said.args if a[3] is True and (m := re.search(r"-> (\w+)$", a[1]))]
    views = [f"{x}: View" for x in dict.fromkeys(made) if x not in ("View", "Void") and not any(re.match(rf"{x} (:|==)|{x}:", w) for w in said.where + said.generics + more)] + sorts
    for args in calls:
        ins = [given(a, n) for n, a in enumerate(args)]
        put = ", ".join((f"{a[0]}: " if a[0] else "") + i[1] for a, i in zip(args, ins))
        takes = [i[0] for i in ins]
        if said.kind == "case": takes = [re.sub(r"^(a\d+): (?=(@\w+ )*\(.*->)", r"\1: @escaping ", x) for x in takes]
        does = ("try " if "throws" in said.effects else "") + ("await " if "async" in said.effects else "")
        r, back = said.result, None
        opaque = r is not None and re.search(r"\bsome\b", r)
        on = "" if free else (me if isStatic else "me") + "."
        if said.kind in ("var", "let"):
            call = f"{on}{said.name}"
        elif said.kind == "case":
            call, r, opaque = f"{me}.{said.name}" + (f"({put})" if args else ""), me, False
        elif said.kind == "init":
            call, r, opaque = f"{me}({put})", me + ("?" if said.failable else ""), False
        elif said.kind == "subscript":
            call = f"{on[:-1]}[{put}]"
        elif not re.match(r"[\w`]", said.name):
            call = f"a0 {said.name} a1" if len(args) == 2 else f"a0{said.name}" if "postfix" in said.words else f"{said.name}a0"
            call = call.replace("a0", ins[0][1]).replace("a1", ins[1][1] if len(ins) > 1 else "a1")
        else:
            call = f"{on}{said.name}({put})"
        if r in (None, "Void", "()"): body = f"{does}{call}"
        elif opaque or len(args) < len(said.args) and said.kind != "init": body = f"_ = {does}{call}"
        else: body = f"let _: {r} = {does}{call}"
        if said.sets and args == said.args and not opaque:
            takes.append("new: " + ("@escaping " if re.match(r"(@\w+ )*\(.*->", r) else "") + r)
            body += f"; {call} = new"
        needs = "" if free or isStatic or said.kind in ("init", "case") else "var me = self; _ = me; "
        g = ""
        # What only comes back speaks of is known by whoever asks for it.
        returns = ""
        if body.startswith("let _: ") and any(not re.search(rf"\b{re.match(r'(?:each )?(\w+)', x)[1]}\b", " ".join(takes)) for x in said.generics): returns, body = f" -> {r}", body.replace(f"let _: {r} =", "return", 1)
        # What nothing that is given speaks of has a value of its own too.
        uses = " ".join(takes + ([r] if r and said.kind != "init" and not opaque and len(args) == len(said.args) else []))
        names = [re.match(r"(?:each )?(\w+)", x)[1] for x in said.generics]
        out = {x for x in names if not re.search(rf"\b{x}\b", uses)} if len(args) < len(said.args) else set()
        gone = re.compile(r"\b(" + "|".join(out) + r")\b") if out else None
        generics = [x for x, y in zip(said.generics, names) if y not in out]
        where = [x for x in said.where if not (gone and gone.search(x))]
        inner = [re.sub(rf"^(\w+) == \1<", rf"\1 == {module}.\1<", x) for x in where]
        where = inner + [x for x in views if not (gone and gone.search(x))] + [f"{m[1]} == EmptyView" for a in said.args if a not in args and a[2] == "{ EmptyView() }" and (m := re.search(r"-> (\w+)$", a[1])) and m[1] not in out]
        # (What has an ID can be told apart, which its declaration takes as said.)
        for t in dict.fromkeys(re.findall(r"(?<![\w.])([\w.]+)\.ID\b", " ".join(where + [a[1] for a in args]))):
            if t in " ".join(generics) and not any(re.match(re.escape(t) + r"\s*:\s*Identifiable", x) for x in where + generics): where.append(f"{t}: Identifiable")
        # (Nor does it say that what it is of has to be comparable for it to be so.)
        if said.name in ("==", "<") and not more and kind != "protocol" and args and (m := re.search(r"<([\w, ]+)>$", args[0][1])): where += [f"{x}: {'Equatable' if said.name == '==' else 'Comparable'}" for x in parts(m[1]) if re.fullmatch(r"\w+", x)]
        w = f" where {', '.join(where)}" if where else ""
        more = more + [f"{t}: Identifiable" for t in dict.fromkeys(re.findall(r"(?<![\w.])([\w.]+)\.ID\b", " ".join(more))) if not any(re.match(re.escape(t) + r"\s*:\s*Identifiable", x) for x in more)]
        g = f"<{', '.join(generics)}>" if generics else ""
        effects = (" async" if "async" in said.effects else "") + (" throws" if "throws" in said.effects else "")
        static = "static " if not free and (isStatic or said.kind in ("init", "case")) else ""
        one = f"{alone}{static}func t_{g}({', '.join(takes)}){effects}{returns}{w} {{ {needs}{body} }}"
        lines.append(one if free else f"extension {owner}{' where ' + ', '.join(more) if more else ''} {{ {one} }}")
    return lines

def main():
    args = [a for a in sys.argv[1:] if not a.startswith("-")]
    if len(args) != 1: sys.exit(__doc__)
    module, old = args[0], "--old" in sys.argv
    only = next((a[7:] for a in sys.argv[1:] if a.startswith("--only=")), "")
    index = os.path.join(KEPT, "index", module.lower() + ".json")
    if not fetch(f"/index/{module.lower()}", index): sys.exit(f"no index of {module}")
    owners, all_ = {}, {}
    def look(n, whole):
        kind, path, title = n.get("type"), n.get("path") or "", n.get("title", "")
        if kind in ("struct", "class", "enum", "protocol", "actor"): owners[path] = (title.split("<")[0], kind); whole = path
        elif kind in ("method", "init", "func", "op", "subscript", "property", "case", "var") and bool(n.get("deprecated")) == old and "/bundleresources/" not in path:
            if not whole or path.startswith(whole + "/"): all_.setdefault(path, whole if whole and path.startswith(whole + "/") else None)
        for k in n.get("children", []): look(k, whole)
    for n in json.load(open(index))["interfaceLanguages"]["swift"]: look(n, None)
    # A name of another module's type, or a function of nobody, stands under the module itself.
    paths = [p for p in all_ if re.search(only, p)]
    def get(ps):
        with concurrent.futures.ThreadPoolExecutor(4) as x: list(x.map(lambda p: fetch(p + ".json", page(p)), ps))
    get(paths)
    def read(p):
        try: return json.load(open(page(p)))
        except Exception: return None
    def decls(d): return [q for s in d.get("primaryContentSections", []) if s.get("kind") == "declarations" for q in s["declarations"] if "iOS" in (q.get("platforms") or ["iOS"])]
    # Those that share a page: each has one of its own too, which says where it stands.
    others = {}
    for p in paths:
        for q in decls(read(p) or {}):
            for o in (q.get("otherDeclarations") or {}).get("declarations", []): others[o["identifier"].split("com.apple.")[1].split("/", 1)[1].join(["/", ""]).lower()] = all_[p]
    get(list(others))
    if "--fetch" in sys.argv: return
    every = {**{p: all_[p] for p in paths}, **others}
    lines, whose, blind, odd = [], [], 0, 0
    def newer(d):
        systems = d["metadata"].get("platforms")
        phone = next((s for s in systems or [] if s["name"] == "iOS"), None)
        if systems and (phone is None or phone.get("unavailable")): return True
        if bool(phone and (phone.get("deprecatedAt") or phone.get("deprecated"))) != old: return True
        return bool(phone and [int(n) for n in re.findall(r"\d+", phone.get("introducedAt", "0"))] > SDK)
    for p, o in every.items():
        d = read(p)
        if d is None: blind += 1; continue
        if newer(d) or not decls(d): continue
        home = [m["name"] for m in d["metadata"].get("modules", [])]
        text = "".join(t["text"] for t in decls(d)[0]["tokens"])
        owner, kind = owners.get(o, ("", ""))
        try: new = asks(owner, kind, Said(text), told(d, module), module)
        except (ValueError, AttributeError, IndexError, TypeError): odd += 1; continue
        for n, l in enumerate(new): lines.append(l); whose.append((p, owner if not home or module in home else f"{owner} (of {home[0]})", " ".join(text.split()), n))
    check = os.environ.get("CHECK") or os.path.join(ROOT, "../packages/swift/kova-out/release/check")
    both = [m for d in sorted(os.listdir(ROOT + "/modules")) if d.startswith("_") and module in d.split("_") for m in d.split("_")[1:]] + public.users(module)
    with tempfile.TemporaryDirectory() as folder:
        file = os.path.join(folder, "asked.swift")
        with open(file, "w") as f:
            print("; ".join(f"import {m}" for m in dict.fromkeys(["Foundation", "SwiftUI", "UIKit", module, *both])), file=f)
            for n, l in enumerate(lines): print(l.replace("func t_", f"func t{n}_", 1), file=f)
        if "--source" in sys.argv: print(open(file).read()); return
        r = subprocess.run([check, f"--lib={ROOT}/lib", f"--lib={ROOT}/modules", file], capture_output=True, text=True)
    out = r.stdout + r.stderr
    if "problems" not in out or "no such module" in out: sys.exit(f"{check} (is it built as the compiler is now?): {out[:2000]}")
    found = {}
    for n, m in re.findall(r"asked\.swift:(\d+):\d+: (.*)", out): found.setdefault(int(n) - 2, m)
    by, count, names = collections.defaultdict(dict), 0, 0
    for n, m in sorted(found.items()):
        if not 0 <= n < len(whose): continue
        p, owner, text, k = whose[n]
        if re.search(r"no member|cannot find|[Nn]o such|no type|is not a member type", m):
            names += 1
            if "--names" not in sys.argv: continue
        if k and (p, text) in by[owner]: continue
        by[owner][(p, text)] = ("without what has a value of its own: " if k else "") + m
    for o in sorted(by):
        if not by[o]: continue
        print("##", o or "(nobody's)")
        for (p, text), m in by[o].items(): count += 1; print(f"  {text}\n      {m}")
    print(f"{module}: {len(every)} declarations, {len(lines)} calls, {count} that can't be called so" + (f"; {names} more speak of what is missing" if names and "--names" not in sys.argv else "") + (f"; {odd} that weren't understood" if odd else "") + (f"; {blind} whose page didn't come" if blind else ""))
if __name__ == "__main__": main()
