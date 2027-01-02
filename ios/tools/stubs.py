#!/usr/bin/env python3
"""Writes what a framework has and ours hasn't, as Swift that says so when it is used: modules/<Module>/Rare/Names.swift.

    ios/tools/stubs.py AVFoundation [values.txt …]

What is missing is what `public.py <Module> --strict --paths` says; a name that somebody writes for real goes from the file the next time.
Such a file is in parts, each with the words that it is for, and a part is read only by an app that has one of them (see rare.kova in
packages/swift). Everything in it compiles and ends in `unready`, but for constants: those have the values that Apple's own answered, which
are in lines `AVFileType.mov = com.apple.quicktime-movie` of the given files. One that isn't in them says `unready`, too.
What can't be added from outside (a case of an enum that is there, something that a protocol asks for) is told at the end.
"""
import collections, io, json, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import public

# Of what a class of Objective-C is, this says nothing.
DULL = {"CVarArg", "CustomDebugStringConvertible", "CustomStringConvertible", "NSObjectProtocol", "SendableMetatype", "BitwiseCopyable", "Copyable", "Escapable", "ExpressibleByArrayLiteral", "SetAlgebra", "NSSecureCoding", "NSCoding",
        "CustomReflectable", "AnyObject", "NSCopying", "NSMutableCopying", "Encodable", "Decodable", "Codable", "MLTensorScalar", "CKRecordValueProtocol", "DefaultInitializable"}

class Node:
    def __init__(self, path):
        self.path, self.inside = path, []
        d = json.load(open(public.page(path)))
        m = d["metadata"]
        self.kind, self.title, self.required, self.about = m.get("symbolKind"), m.get("title", ""), m.get("required", False), m.get("externalID", "")
        said = [q for s in d.get("primaryContentSections", []) if s.get("kind") == "declarations" for q in s["declarations"]]
        said = next((q for q in said if "iOS" in (q.get("platforms") or ["iOS"])), None)
        self.said = " ".join("".join(t["text"] for t in said["tokens"]).split()) if said else ""
        self.ways = {r["type"]: [re.sub(r"-(swift\.\w+|\w{4,5})$", "", i.split("/")[-1]) for i in r["identifiers"]] for r in d.get("relationshipsSections", [])}
        rule = "".join(t.get("code", t.get("text", "")) for t in (m.get("conformance") or {}).get("constraints", []))
        rule = re.sub(r",? and ", ", ", rule.rstrip(".")).replace(" inherits ", ": ").replace(" conforms to ", ": ").replace(" is ", " == ")
        self.rule = f" where {rule}" if rule else ""
    @property
    def isType(self): return self.kind in ("class", "struct", "enum", "protocol", "actor")
    @property
    def name(self): return self.title.split(".")[-1].split("<")[0]

def outer(text, mark):
    """Where `mark` is first, outside of all brackets, or -1"""
    d = 0
    for i, c in enumerate(text):
        if c in "([{<": d += 1
        elif c in ")]}" or (c == ">" and text[i - 1] != "-"): d -= 1
        elif d == 0 and text.startswith(mark, i): return i
    return -1

class Writer:
    def __init__(self, module, values):
        self.module, self.values, self.hand, self.titles = module, values, [], {}
        def walk(n):
            for c in n:
                if c.get("path"): self.titles[c["path"].lower()] = re.sub(r"<.*", "", c.get("title", ""))
                walk(c.get("children", []))
        walk(json.load(open(os.path.join(public.KEPT, "index", module.lower() + ".json")))["interfaceLanguages"]["swift"])

    def clean(self, n):
        s = re.sub(r"@(nonobjc|objc|frozen|NSCopying|discardableResult|preconcurrency|unsafe|backDeployed\([^)]*\)|available\([^)]*\)|inlinable|export\([^)]*\))\s*", "", n.said)
        s = re.sub(r"\b(optional|open|public|final|override|dynamic|weak|unowned(\(\w+\))?|required)\s+", "", s)
        return re.sub(r"\bnonisolated\(nonsending\)\s+", "", s).strip()

    def above(self, n):
        """The types above a class, by their names"""
        out, at = [], n
        while at:
            up = (at.ways.get("inheritsFrom") or [None])[0]
            if not up: break
            out.append(up)
            at = next((t for t in self.types if t.name == up), None)
        return out

    def overrides(self, n, owner):
        name = re.match(r"(?:\w+ )*?(?:var|let|func|init|subscript) ?(\w*)", self.clean(n))
        if not owner or owner.kind != "class" or not name: return False
        called, labels = name.group(1) or ("init" if "init" in n.title else "subscript"), re.search(r"\(([^()]*)\)", n.path.split("/")[-1])
        if called == "init" and labels and labels.group(1) == "" and owner.about.startswith("c:"): return True
        for up in self.above(owner):
            at = next((t for t in self.types if t.name == up), None)
            if at:
                if any(m.path.split("/")[-1] == n.path.split("/")[-1] for m in at.inside): return True
            elif n.kind == "property":
                if any(w in public.above(up) for w in public.props.get(called, ())): return True
            elif any(w in public.above(up) and public.fits([l for l in (labels.group(1) if labels else "").split(":") if l], [(l.lower(), h) for l, h in ps]) for w, ps in public.funcs.get(called, ())): return True
        return False

    def value(self, owner, name):
        for k in (f"{owner}.{name}", name):
            if k in self.values: return self.values[k]
        return None

    def literal(self, v, number): return v if number else json.dumps(v, ensure_ascii=False).replace("\\/", "/")

    def member(self, n, owner, full, isOpen):
        """The lines of one member of a type, or of the module"""
        s, out = self.clean(n), []
        kindOf = owner.kind if owner else None
        who = full or self.module
        no = f'{{ no("{who}") }}'
        pub = "" if kindOf == "protocol" else "open " if isOpen and kindOf == "class" and not re.match(r"(static|convenience|init|nonisolated init)", s) else "public "
        over = "override " if kindOf == "class" and self.overrides(n, owner) else ""
        if n.kind in ("property", "var"):
            m = re.match(r"(.*?)\b(let|var) (`?\w+`?)(?:\s*:\s*(.*?))?\s*(\{.*\})?$", s)
            if not m: self.hand.append(f"{who}: {n.said}"); return []
            before, _, name, type_, ways = m.groups()
            isStatic, ways = "static" in before or "class" in before or n.kind == "var", ways or ""
            type_ = (type_ or "Any").strip()
            if isStatic and not ("set" in ways):
                v = self.value(full, name.strip("`"))
                # The type may say by which number or word it is made.
                raw = self.raws.get(type_.split(".")[-1]) or {"String": "String", "Int": "Int", "Double": "Double", "Float": "Float"}.get(type_)
                if v is not None and raw:
                    text = self.literal(v, raw != "String")
                    made = text if type_ in ("String", "Int", "Double", "Float") else f"{type_}(rawValue: {text})"
                    if not re.search(r"\?$", type_): return [f"public {before}let {name}: {type_} = {made}".replace("class ", "static ")]
            if kindOf == "protocol":
                out.append(f"{before}var {name}: {type_} {ways or '{ get }'}")
                return out
            sets = "set" in ways or not ways and _ == "var"
            effects = re.search(r"get\s+(async throws|async|throws)", ways)
            body = f"{{ get {effects.group(1)} {no} }}" if effects else f"{{ get {no} set {no} }}" if sets else no
            out.append(f"{pub}{over}{before}var {name}: {type_} {body}")
        elif n.kind == "case": out.append(s)
        elif n.kind in ("method", "func", "init", "op", "subscript"):
            if n.kind == "op" and not re.search(r"\b(static )?(prefix |postfix )?func", s): self.hand.append(f"{who}: {n.said}"); return []
            if kindOf == "protocol":
                # What a protocol asks for has no values of its own.
                while (i := s.find(" = ")) >= 0:
                    j = outer(s[i + 3:], ",") ; k = outer(s[i + 3:], ")")
                    ends = [e for e in (self.closing(s, i + 3),) if e >= 0]
                    s = s[:i] + s[ends[0]:]
                return [s]
            if n.kind == "init":
                if "required" in n.said or re.search(r"init\??\(coder", s): return []
                fields = {f.name for f in owner.inside if f.kind == "property" and "static" not in f.said} if owner else set()
                names = re.findall(r"(\w+)(?: \w+)?:", s[s.find("("):])
                if kindOf == "struct" and names and set(names) <= fields and self.holds(owner): return [f"public {s} {{ " + "; ".join(f"self.{a} = {a}" for a in names) + " }"]
                if over and "convenience" in s: over = ""
                pub = "public "
            where = outer(s, " where ")
            out.append(f"{pub}{over}{s} {no}")
            more = self.waits(s)
            if more and n.kind == "method": out.append(f"{pub}{over}{more} {no}")
        elif n.kind in ("typealias", "associatedtype"):
            out.append(("" if kindOf == "protocol" else "public ") + s)
        else: self.hand.append(f"{who}: {n.said}")
        return out

    def closing(self, s, i):
        d = 0
        while i < len(s):
            c = s[i]
            if c in "([{<": d += 1
            elif c in ")]}>" and s[i - 1] != "-":
                if d == 0: return i
                d -= 1
            elif c == "," and d == 0: return i
            i += 1
        return -1

    def waits(self, s):
        """The same with `async`, for what has a completion handler"""
        m = re.search(r",? ?(\w*[cC]ompletionHandler|completion|handler)(?: \w+)?: (@escaping )?(@MainActor )?(@Sendable )?\((.*?)\) -> Void(\)?)\)?( = nil)?\)$", s)
        if not m or "func" not in s or "async" in s: return None
        a = m.group(5)
        parts, k = [], 0
        for p in public.split(a): parts.append(re.sub(r"^\s*(_ )?\w+: ", "", p).strip())
        throws = bool(parts) and re.fullmatch(r"\(any Error\)\?", parts[-1])
        if throws: parts = [p[:-1] if p.endswith("?") else p for p in parts[:-1]]
        back = "" if not parts else f" -> {parts[0]}" if len(parts) == 1 else f" -> ({', '.join(parts)})"
        return s[:m.start()] + ") async" + (" throws" if throws else "") + back

    def holds(self, n):
        """Whether a struct has nothing but what it is made with"""
        return n.kind == "struct" and not any(f.kind == "property" and "static" not in f.said and re.search(r"\{ get( |$|\})", f.said) and "set" not in f.said for f in n.inside)

    def type(self, n, full, deep=0):
        pad, s = "    " * deep, self.clean(n)
        ups = [u for u in n.ways.get("inheritsFrom", []) + n.ways.get("conformsTo", []) if u not in DULL]
        raw = self.raws.get(n.name) if n.kind == "struct" else None
        if "OptionSet" in ups: ups = ["OptionSet"] + [u for u in ups if u == "Sendable"]
        elif raw: ups = [u for u in ups if u not in ("Equatable", "RawRepresentable")]
        elif "Hashable" in ups: ups = [u for u in ups if u != "Equatable"]
        if n.kind == "class": ups = ["NSObject" if u == "NSObject-swift.class" else u for u in ups if u not in ("Hashable", "Equatable")]
        if n.kind == "protocol": ups = ["NSObjectProtocol"] * ("NSObjectProtocol" in n.ways.get("inheritsFrom", [])) + [u for u in ups if u != "Equatable"]
        known = lambda u: u in public.types or any(t.name == u for t in self.types) or u in ("Hashable", "Equatable", "Comparable", "Sendable", "Error", "Identifiable", "CaseIterable", "OptionSet", "RawRepresentable", "NSObject", "NSObjectProtocol", "Sequence", "Collection", "AsyncSequence", "AsyncIteratorProtocol", "IteratorProtocol")
        ups = list(dict.fromkeys(u for u in ups if known(u)))
        if n.kind == "class" and ups and "Sendable" in ups: ups = [u for u in ups if u != "Sendable"] + ["@unchecked Sendable"]
        cases = [c for c in n.inside if c.kind == "case"]
        number = None
        if n.kind == "enum" and "RawRepresentable" in ups:
            ups = [u for u in ups if u not in ("RawRepresentable", "Hashable", "Equatable")]
            values = [self.value(full, c.name) for c in cases]
            number = "String" if any(v is not None and not re.fullmatch(r"-?\d+", v) for v in values) else "Int"
            ups = [number] + ups
        m = re.match(r"(?:@MainActor )?(?:class|struct|enum|protocol|actor) (\w+)(<[^:]*>)?", s)
        head = f"{m.group(1)}{m.group(2) or ''}" if m else n.name
        where = s[outer(s, " where "):] if outer(s, " where ") >= 0 else ""
        word = {"class": "open class" if n.about.startswith("c:") else "public class", "protocol": "public protocol"}.get(n.kind, "public " + n.kind)
        if n.about.startswith("c:") and n.kind in ("struct", "enum"): word = (f'@_foreign("{self.foreign(n)}") ' if self.foreign(n) != n.name else "@_foreign ") + word
        if "@MainActor" in n.said: word = "@MainActor " + word
        out = [f"{pad}{word} {head}{': ' + ', '.join(ups) if ups else ''}{where} {{"]
        if raw:
            sort = raw
            out.append(f"{pad}    public let rawValue: {sort}; public init(rawValue: {sort}) {{ self.rawValue = rawValue }}" + ("" if "OptionSet" in ups else f"; public init(_ rawValue: {sort}) {{ self.rawValue = rawValue }}"))
        if cases:
            if number:
                said, last = [], -1
                for c in cases:
                    v = self.value(full, c.name)
                    if v is None and number == "Int": v = str(last + 1); self.guessed.append(f"{full}.{c.name}")
                    if number == "Int": last = int(v)
                    said.append(c.name if v is None else f"`{c.name}` = {self.literal(v, number == 'Int')}" if c.name in ("default", "none", "repeat", "in", "self") and c.name != "none" else f"{c.name} = {self.literal(v, number == 'Int')}")
                out.append(f"{pad}    case " + ", ".join(said))
            else: out += [f"{pad}    {self.clean(c)}" for c in cases]
        later = []
        for c in n.inside:
            if c.isType: out += self.type(c, f"{full}.{c.name}", deep + 1); continue
            if c.kind == "case" or raw and re.search(r"/(init\(rawvalue:\)|init\(_:\)|rawvalue|hash\(into:\))$", c.path): continue
            if number and re.search(r"/init\(rawvalue:\)", c.path): continue
            if n.kind == "struct" and c.kind == "property" and "static" not in c.said and self.holds(n) and not raw and any("init(" in x.said and ":" in x.said for x in n.inside): out.append(f"{pad}    public var {re.sub(r'^(nonisolated )?(var|let) ', '', re.sub(r' *{.*', '', self.clean(c)))}"); continue
            if n.kind == "protocol" and not c.required and c.kind in ("method", "property"):
                later.append(c)
            for line in self.member(c, n, full, n.about.startswith("c:")): out.append(f"{pad}    {line}")
        out.append(pad + "}")
        if later:
            out.append(f"extension {full} {{")
            for c in later:
                kind, n.kind = n.kind, "struct"
                try: lines = self.member(c, n, full, False)
                finally: n.kind = kind
                for line in lines[:1]:
                    # A delegate that doesn't say a thing is asked for nothing.
                    line = re.sub(r" \{ no\(.*\) \}$", " {}", line) if c.kind == "method" and " -> " not in line.rsplit(")", 1)[-1] else line
                    out.append(f"    {line}")
            out.append("}")
        return out

    def foreign(self, n):
        m = re.match(r"c:(?:objc\(\w+\)|@\w+@|@T@|@EA?@)(\w+)", n.about)
        return m.group(1) if m else n.name

    def write(self, paths):
        own = f"/documentation/{self.module.lower()}/"
        nodes = {p: Node(p) for p in paths if p.startswith(own)}
        self.types, self.guessed, self.raws = [n for n in nodes.values() if n.isType], [], {}
        # By what the structs that stand for a word or a number are made.
        for n in self.types:
            if n.kind == "struct" and "RawRepresentable" in n.ways.get("conformsTo", []):
                made = next((re.search(r"rawValue(?: \w+)?: ([\w.]+)", m.said) for p, m in nodes.items() if p.startswith(n.path + "/init(rawvalue:)")), None)
                self.raws[n.name] = made.group(1) if made else "UInt" if "OptionSet" in n.ways["conformsTo"] else "String"
        for t, ups in public.conf.items():
            if "OptionSet" in ups: self.raws.setdefault(t, "UInt")
        self.raws.update({"Name": "String"})
        for f in public.glob.glob(f"{public.ROOT}/modules/**/*.swift", recursive=True):
            for m in re.finditer(r"struct (\w+)[^{\n]*\{[^\n]*?rawValue: (String|Int|UInt|Int32|UInt32)\b", open(f).read()): self.raws.setdefault(m.group(1), m.group(2))
        tops, loose = [], collections.defaultdict(list)
        for p, n in nodes.items():
            up = p.rsplit("/", 1)[0]
            # A name with a slash in it is an operator.
            while up + "/" != own and up not in nodes and up.lower() not in self.titles: up = up.rsplit("/", 1)[0]
            if up in nodes and nodes[up].isType: nodes[up].inside.append(n)
            elif up + "/" == own: (tops if n.isType else loose[""]).append(n)
            else: loose[up].append(n)
        parts = []
        for n in tops: parts.append(([n.name], self.type(n, n.name)))
        for n in loose.pop("", []):
            lines = self.member(n, None, "", False)
            if lines: parts.append(([re.split(r"\W", n.title.split("(")[0].split(" ")[-1])[0]], lines))
        for up, all_ in loose.items():
            full = self.titles[up.lower()].split(" ")[-1]
            kind = self.kinds(up)
            for n in all_:
                if n.isType: parts.append(([n.name], [f"extension {full} {{"] + self.type(n, f"{full}.{n.name}", 1) + ["}"])); continue
                if n.kind == "case" or kind == "protocol" and n.required: self.hand.append(f"{full}: {n.said}"); continue
                if n.kind == "init" and "RawRepresentable" in self.clean(n): continue
                owner = type("Owner", (), {"kind": "struct", "inside": [], "about": "", "name": full.split(".")[-1]})()
                lines = self.member(n, owner, full, False)
                if not lines: continue
                labels = [l for l in re.findall(r"(\w+)(?: \w+)?:", self.clean(n).split("(", 1)[-1]) if len(l) > 3]
                word = re.split(r"\W", n.title.split("(")[0].split(" ")[-1])[0] if n.kind != "init" else max(labels, key=len, default=full.split(".")[-1])
                parts.append(([word], [f"extension {full}{n.rule} {{"] + [f"    {l}" for l in lines] + ["}"]))
        return parts

    def kinds(self, path):
        f = public.page(path)
        return json.load(open(f))["metadata"].get("symbolKind") if os.path.exists(f) else None

def main():
    args = [a for a in sys.argv[1:] if not a.startswith("-")]
    if not args: sys.exit(__doc__)
    module, values = args[0], {}
    for f in args[1:]:
        for line in open(f):
            k, _, v = line.rstrip("\n").partition(" = ")
            if _: values[k] = v
    sys.argv, old, keep = ["public.py", module, "--strict", "--paths"], sys.stdout, io.StringIO()
    sys.stdout = keep
    try: public.main()
    finally: sys.stdout = old
    w = Writer(module, values)
    parts = w.write(keep.getvalue().split())
    folder = f"{public.ROOT}/modules/{module}/Rare"
    head = f"{folder}/Names.swift"
    first = open(head).read().split("\n// words: ")[0].rstrip() + "\n" if os.path.exists(head) else f"// What {module} has beyond what is done here, so that an app that names it compiles: it says so when it is used.\n// Written by ios/tools/stubs.py from Apple's list of its names; what is done for real is taken from here by writing this again.\n\nimport Foundation\n\n"
    if "private func no(" not in first: first += "\nprivate func no(_ who: String, _ what: String = #function) -> Never { unready(\"\\(who).\\(what)\") }\n"
    os.makedirs(folder, exist_ok=True)
    with open(head, "w") as f:
        f.write(first)
        for words, lines in sorted(parts, key=lambda p: p[0][0].lower()): f.write("\n// words: " + " ".join(words) + "\n" + "\n".join(lines) + "\n")
    print(f"{module}: {len(parts)} parts, {os.path.getsize(head) // 1024} KB; {len(w.guessed)} numbers of cases guessed")
    for h in w.hand: print("  by hand:", h[:200])
main()
