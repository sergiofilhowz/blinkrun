#!/usr/bin/env python3
"""Which of Apple's public names for iOS are missing here, by the index of its documentation.

    ios/tools/public.py SwiftUI            what an iPhone has and we haven't, by the type it belongs to
    ios/tools/public.py SwiftUI --strict   also what we have only on another type that isn't above its own
    ios/tools/public.py SwiftUI --old      instead of these what is deprecated, which older apps still use and an iPhone still does
    ios/tools/public.py SwiftUI --exact    the same, and our compiler is asked whether each member is on the very type that it stands on
    ios/tools/public.py SwiftUI --paths    the paths of their pages, one in a line (for ios/tools/stubs.py)
    ios/tools/public.py Foundation --only='/(nsurl|http)'   only what has such a path, for a module that is shared out

It reads the index and, for what seems to be missing, the page of each name: that says for which systems it is and how it is
declared. Both are public, are asked for once, four at a time, and are kept in ~/.cache/blinkrun/docs (BLINKRUN_DOCS). Nothing of
them goes into the repository.

Functions are compared with the labels of their arguments; ours may have more, if those have a value of their own. A name that
stands on any type of ours counts, unless it is an `init`: so without --strict this is a lower bound, and with it there is now and
then one that is there after all. It knows a type by the last part of its name alone (`Reason`, `Status`), and takes a variable of the same
name anywhere for a member, so it misses some too: --exact finds those. It needs packages/swift built for release (or CHECK=<binary>), and
says nothing of labels, of subscripts, of what an extension of another module's type has and of what is a protocol's own, as `.automatic`. What is deprecated on iOS (without --old), or isn't for it, or came after the system that is imitated here, is left out.
"""
import collections, concurrent.futures, glob, hashlib, json, os, re, subprocess, sys, tempfile, time, urllib.parse, urllib.request
ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
KEPT = os.environ.get("BLINKRUN_DOCS") or os.path.expanduser("~/.cache/blinkrun/docs")
# What is newer than the system that is imitated here isn't missing.
SDK = [27, 2]
DATA = "https://developer.apple.com/tutorials/data"

def fetch(url, to):
    if os.path.exists(to): return True
    os.makedirs(os.path.dirname(to), exist_ok=True)
    try:
        r = urllib.request.Request(DATA + urllib.parse.quote(url, safe="/():_-.,'!&=+*<>~|^%@"), headers={"User-Agent": "curl"})
        with urllib.request.urlopen(r, timeout=40) as f: body = f.read()
        part = f"{to}.{os.getpid()}"
        with open(part, "wb") as f: f.write(body)
        os.rename(part, to)
        time.sleep(0.1)
        return True
    except Exception as e:
        print(f"  {url}: {e}", file=sys.stderr)
        return False
def page(path): return os.path.join(KEPT, "pages", hashlib.sha1(path.encode()).hexdigest() + ".json")

# ---- ours

def strip(s):
    out=[];i=0;n=len(s)
    while i<n:
        c=s[i]
        if s.startswith('//',i):
            j=s.find('\n',i); i=n if j<0 else j; continue
        if s.startswith('/*',i):
            j=s.find('*/',i); i=n if j<0 else j+2; continue
        if s.startswith('"""',i):
            j=s.find('"""',i+3); i=n if j<0 else j+3; out.append('""'); continue
        if c=='"':
            i+=1; depth=0
            while i<n:
                if s[i]=='\\' and i+1<n and s[i+1]=='(':
                    depth=1; i+=2
                    while i<n and depth:
                        if s[i]=='(':depth+=1
                        elif s[i]==')':depth-=1
                        elif s[i]=='"':
                            i+=1
                            while i<n and s[i]!='"':
                                i+=2 if s[i]=='\\' else 1
                        i+=1
                    continue
                if s[i]=='\\': i+=2; continue
                if s[i]=='"': break
                i+=1
            i+=1; out.append('""'); continue
        out.append(c); i+=1
    return ''.join(out)
def match(s,i,a,b):
    d=0
    while i<len(s):
        if s[i]==a: d+=1
        elif s[i]==b and not(b=='>' and s[i-1]=='-'):
            d-=1
            if d==0: return i
        i+=1
    return len(s)
def split(p):
    out=[];d=0;cur=''
    for k,c in enumerate(p):
        if c in '([{<': d+=1
        elif c in ')]}' or (c=='>' and p[k-1]!='-'): d-=1
        if c==',' and d==0: out.append(cur);cur=''
        else: cur+=c
    if cur.strip(): out.append(cur)
    return out
funcs=collections.defaultdict(list); props=collections.defaultdict(set); types=set(); within=set(); protocols=set(); conf=collections.defaultdict(set)
kw=re.compile(r'\b(func|init|subscript|struct|class|enum|protocol|extension|actor|typealias|associatedtype|var|let|case|macro)\b|[{}]')
def scan(s):
    i=0; stack=[]; depth=0; pend=None
    while True:
        m=kw.search(s,i)
        if not m: break
        t=m.group(0); i=m.end()
        if t=='{': stack.append(pend); pend=None; continue
        if t=='}':
            if stack: stack.pop()
            continue
        owner=next((x for x in reversed(stack) if x),None)
        if t in('struct','class','enum','protocol','extension','actor'):
            k=re.match(r'\s*`?([\w.]+)`?',s[i:])
            if not k or s[max(0,m.start()-1)]=='.' : continue
            if t=='class' and k.group(1) in('func','var','let','subscript'): continue
            name=k.group(1).split('.')[-1]; types.add(name); pend=name
            if t=='protocol': protocols.add(name)
            if t!='extension' and owner: within.add((owner.lower(),name.lower()))
            j=s.find('{',i); head=s[i:j if j>0 else i+200]
            if ':' in head: conf[name]|=set(re.findall(r'\w+',head.split(':',1)[1]))
            continue
        if t in('typealias','associatedtype'):
            k=re.match(r'\s*(\w+)',s[i:]); 
            if k: types.add(k.group(1)); props[k.group(1)].add(owner); within.add(((owner or '').lower(),k.group(1).lower()))
            continue
        if t in('var','let','case'):
            line=s[i:i+4000].split('\n')[0]
            for part in split(line.split('{')[0] if t=='var' and '=' not in line.split('{')[0] else line):
                k=re.match(r'\s*`?(\w+)`?',part)
                if k: props[k.group(1)].add(owner)
            for a in re.findall(r'\((\w[\w, ]*)\)',line[:300]):
                for k in a.split(','): props[k.strip()].add(owner)
            continue
        if t in('func','init','subscript','macro'):
            if t in('func','macro'):
                k=re.match(r'\s*(`?\w+`?|[^\s\w(<]+)',s[i:])
                if not k: continue
                name=k.group(1).strip('`'); i+=k.end()
            else:
                if s[m.start()-1]=='.': continue
                name=t
                if i<len(s) and s[i] in '?!': i+=1
            while i<len(s) and s[i].isspace(): i+=1
            if i<len(s) and s[i]=='<': i=match(s,i,'<','>')+1
            if i>=len(s) or s[i]!='(': continue
            j=match(s,i,'(',')'); ps=[]
            for p in split(s[i+1:j]):
                q=re.sub(r'^\s*(@[\w.]+(<[^>]*>)?(\([^)]*\))?\s*)*','',p)
                k=re.match(r'`?(\w+)`?(\s+`?\w+`?)?\s*:',q)
                if not k: continue
                # (What stands alone is no label of a subscript.)
                word='_' if t=='subscript' and not k.group(2) else k.group(1)
                d=0;has=False
                for a,c in enumerate(q):
                    if c in '([{<': d+=1
                    elif c in ')]}' or(c=='>' and q[a-1]!='-'): d-=1
                    elif c=='=' and d==0 and q[a-1]!='=' : has=True
                ps.append((word,has))
            funcs[name].append((owner,ps)); i=j+1

def ours():
    for d in ("modules", "lib"):
        # What stubs.py wrote is there only to say that it isn't.
        for f in glob.glob(f"{ROOT}/{d}/**/*.swift", recursive=True):
            if "/cases/" not in f and "/programs/" not in f and not ("--paths" in sys.argv and "/Rare/" in f): scan(strip(open(f).read()).replace("<<", "  "))
def fits(labels, ps):
    k = 0
    for l, has in ps:
        if k < len(labels) and labels[k] == l: k += 1
        elif not has: return False
    return k == len(labels)
def above(name, known={}):
    """All that a type gets its members from, by what stands after its name"""
    if name not in known:
        known[name] = {name}
        for up in conf.get(name, ()): known[name] |= above(up)
    return known[name]

# What gives a type its `init(rawValue:)`: a number or words that its cases stand for, or a protocol that has one.
RAW = {"Int", "UInt", "Int8", "UInt8", "Int16", "UInt16", "Int32", "UInt32", "Int64", "UInt64", "String", "Character", "Double", "Float", "CGFloat", "OptionSet", "RawRepresentable"}

def users(module):
    """The modules that add to what this one has: those that import it"""
    def does(d): return any(re.search(rf"^[^/\n]*\bimport {module}\b", open(f).read(), re.M) for f in glob.glob(f"{ROOT}/modules/{d}/**/*.swift", recursive=True))
    return [d for d in sorted(os.listdir(ROOT + "/modules")) if not d.startswith("_") and d != module and os.path.isdir(f"{ROOT}/modules/{d}") and does(d)]

def lacking(module, asked):
    """Those of `asked`, by path, that our compiler finds on no such type: (the type's whole name, whether it is the type's own, the member)"""
    check = os.environ.get("CHECK") or os.path.join(ROOT, "../packages/swift/kova-out/release/check")
    with tempfile.TemporaryDirectory() as folder:
        def fail(asked, of):
            file, all_ = os.path.join(folder, "asked.swift"), list(asked.items())
            with open(file, "w") as f:
                # Each import in the first line, so that the number of a line is that of a name.
                # (`_CoreData_SwiftUI` is there for who imports both.)
                # And its index names what others add to its types.
                both = [m for d in sorted(os.listdir(ROOT + "/modules")) if d.startswith("_") and module in d.split("_") for m in d.split("_")[1:]] + users(module)
                print("; ".join(f"import {m}" for m in dict.fromkeys(["Foundation", "SwiftUI", "UIKit", module, *both])), file=f)
                for n, (_, (owner, isOwn, member)) in enumerate(all_):
                    isOpen = owner in protocols
                    print(f"@MainActor func t{n}{f'<T: {of}{owner}>(_: T.Type)' if isOpen else '()'} {{ let _: Any = {'' if isOwn else chr(92)}{'T' if isOpen else of + owner}.{member} }}", file=f)
            r = subprocess.run([check, f"--lib={ROOT}/lib", f"--lib={ROOT}/modules", file], capture_output=True, text=True)
            # One that doesn't know the modules finds nothing that isn't there, and says so of nothing.
            if "problems" not in r.stdout + r.stderr or "no such module" in r.stdout + r.stderr: sys.exit(f"{check} (is it built as the compiler is now?): {(r.stdout + r.stderr)[:2000]}")
            lines = [int(n) for n in re.findall(r"asked\.swift:(\d+):\d+: (?:.*no member|cannot find|instance member .* cannot be used on type)", r.stdout + r.stderr)]
            return {all_[n - 2][0]: all_[n - 2][1] for n in lines if 2 <= n < len(all_) + 2}
        # Two modules may have a type of this name.
        once = fail(asked, "")
        return set(fail(once, module + ".")) if once else set()

# ---- Apple's

RAW = {"Int", "UInt", "Int32", "UInt32", "Int8", "UInt8", "String", "Double", "CGFloat", "OptionSet"}

def main():
    args = [a for a in sys.argv[1:] if not a.startswith("-")]
    if len(args) != 1: sys.exit(__doc__)
    exact = "--exact" in sys.argv
    strict, module = exact or "--strict" in sys.argv, args[0].lower()
    only = next((a[7:] for a in sys.argv[1:] if a.startswith("--only=")), "")
    index = os.path.join(KEPT, "index", module + ".json")
    if not fetch(f"/index/{module}", index): sys.exit(f"no index of {module}")
    ours()
    low = {t.lower(): t for t in types}
    seen, out, gone, asked = set(), [], [], {}
    def there(owner, all_):
        """One of ours that is on this type or above it"""
        if not strict: return bool(all_)
        up = above(low.get(owner.lower(), owner))
        return any(w is None or w in up for w in all_)
    def made(owner, labels, mine):
        """Whether ours can be made so: it says so itself, or it has that from what it is"""
        name = low.get(owner.lower(), owner)
        if any((w or "").lower() == owner.lower() for w in mine): return True
        up = above(name)
        if labels == ["rawvalue"]: return bool(up & RAW)
        # A class without an `init` of its own has all those of the one above it, and that of a coder has to be in each.
        if labels == ["coder"] or not any((w or "") == name for w, _ in funcs["init"]): return any(w in up for w in mine)
        return False
    def look(n, own, whole=None):
        kind, path, title = n.get("type"), n.get("path") or "", n.get("title", "")
        if kind in ("struct", "class", "enum", "protocol"): own, whole = title.split(".")[-1].split("<")[0], (title.split("<")[0], path + "/")
        if kind in ("struct", "class", "enum", "protocol", "typealias", "associatedtype", "method", "init", "func", "op", "subscript", "property", "case", "var", "macro") and path not in seen and bool(n.get("deprecated")) == ("--old" in sys.argv) and "/bundleresources/" not in path:
            seen.add(path)
            # An article names members of other types too: whose one is stands in its path.
            up = path.split("/")[3:-1]
            owner = re.sub(r"-(swift\.\w+|\w{4,5})$", "", up[-1]) if up else own or "?"
            name = re.sub(r"^((static|class|nonisolated|mutating|convenience|required|final|override|optional|weak|prefix|postfix|infix|dynamic|open|public)\s+)+", "", title)
            if kind in ("struct", "class", "enum", "protocol"):
                ok = own in types
                # `Status` of one type isn't that of another, and with a type goes all that is in it.
                if strict and "." in title.split("<")[0]: ok = any((w.lower(), own.lower()) in within for w in above(title.split("<")[0].split(".")[-2]))
                if not ok: gone.append(path + "/")
            elif any(path.startswith(g) for g in gone): ok = False
            elif kind in ("typealias", "associatedtype"): ok = re.sub(r"^\w+\s+", "", name.split("=")[0]).strip().split("<")[0].split(":")[0].strip().split(".")[-1] in types
            elif kind in ("property", "case", "var"):
                m = re.match(r"(?:(?:var|let|case) )?`?\$?(\w+)", name)
                ok = not m or there(owner, props.get(m.group(1), set()) | {w for w, _ in funcs.get(m.group(1), [])})
            else:
                m = re.match(r"(?:(?:func|macro) )?(init\b|subscript\b|[^\s(<]+)", name)
                called = m.group(1).rstrip("?!").strip("`") if m else ""
                labels = re.search(r"\(([^()]*)\)(-[\w.]+)?$", path)
                labels = [a for a in (labels.group(1) if labels else "").split(":") if a]
                # (An operator's have names that nobody says.)
                mine = {w for w, ps in funcs.get(called or m.group(1), []) if not re.match(r"\w", called) or fits(labels, [(l.lower(), has) for l, has in ps])} if m else {None}
                ok = made(owner, labels, mine) if called == "init" else there(owner, mine)
            asks = exact and whole and path.startswith(whole[1]) and not any(path.startswith(g) for g in gone) and kind in ("property", "case", "var", "method", "func")
            if not ok and not (asks and kind in ("property", "case", "var")): out.append(path)
            elif asks:
                m = re.match(r"(?:(?:var|let|case|func) )?`?(\$?\w+)", name)
                static = re.match(r"(\w+ )*(static|class) ", title) is not None
                # (`.automatic` of a protocol is there for one type alone, which nobody can ask the protocol for.)
                if m and not (static and own in protocols): asked[path] = (whole[0], static or kind not in ("property", "var"), m.group(1) if m.group(1)[0] == "$" else f"`{m.group(1)}`")
        for k in n.get("children", []): look(k, own, whole)
    for n in json.load(open(index))["interfaceLanguages"]["swift"]: look(n, None)
    if exact: out += sorted(lacking(args[0], asked))
    out = [p for p in out if re.search(only, p.lower())]
    with concurrent.futures.ThreadPoolExecutor(4) as x: list(x.map(lambda p: fetch(p + ".json", page(p)), out))
    by, count, blind = collections.defaultdict(list), 0, 0
    for p in out:
        if not os.path.exists(page(p)): blind += 1; continue
        d = json.load(open(page(p)))
        systems = d["metadata"].get("platforms")
        phone = next((s for s in systems or [] if s["name"] == "iOS"), None)
        if systems and (phone is None or phone.get("unavailable")): continue
        if bool(phone and (phone.get("deprecatedAt") or phone.get("deprecated"))) != ("--old" in sys.argv): continue
        if phone and [int(n) for n in re.findall(r"\d+", phone.get("introducedAt", "0"))] > SDK: continue
        said = next(("".join(t["text"] for t in q["tokens"]) for s in d.get("primaryContentSections", []) if s.get("kind") == "declarations" for q in s["declarations"] if "iOS" in (q.get("platforms") or ["iOS"])), None)
        # Without a declaration it isn't in Swift, or is a word of a property list.
        if said is None: continue
        if "--paths" in sys.argv: print(p); continue
        since = (phone or {}).get("introducedAt", "?")
        by["/".join(p.split("/")[3:-1]) or "(types)"].append(f"{since:>6}  {' '.join(said.split())}")
        count += 1
    if "--paths" in sys.argv: return
    for o in sorted(by): print("##", o); print("\n".join(by[o]))
    print(f"{module}: {len(seen)} names, {count} of iOS missing" + (f", {blind} whose page didn't come" if blind else ""))
if __name__ == "__main__": main()
