#!/usr/bin/env python3
"""What an app gives to a function of ios/modules or ios/lib and the function never looks at: silent gaps too.

silent.py finds what is set and never read; this finds what is passed and never read, as the language in
`range(of:options:range:locale:)` when no line of the body names it. It is a list to read through and no check:
much of it is well so (room that is asked for ahead, why something is done, a flag of speed), and some of it gives
another answer than a phone and nobody is told.

    ios/tools/unread.py [module...]      functions that do something, but not with all they are given
    ios/tools/unread.py --empty [...]    those that do nothing whatever they are given

What a protocol asks for and an extension of it does when an app doesn't (as of delegates), types given as `T.self`, and key paths
after a point are left out. So is whatever says `unready`.
"""
import glob
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OWNER = re.compile(r"^(?:@[\w()., :]+ )*(?:open |public |final |nonisolated |indirect )*(class|struct|extension|enum|actor|protocol) ([\w.]+)", re.M)
GIVES = re.compile(r"(?<![\w.])(?:public|open)\b[^\n{;]*?\b(func\s+[^\s(<]+|init[?!]?|subscript)\s*(?:<[^>(]*>)?\(")
# What tells nothing that an answer could hang on
IDLE = re.compile(r"\.Type\b|\bNSZone\b|CFAllocator|dynamicMember|\b_ sender\b|\b(capacity|literalCapacity|interpolationCount|comment|file|line|function|fileID|filePath|column|reason)\b *(_ \w+)?:")


def closed(s, i, a, b):
    """Where the bracket at `i` closes. What stands in quotation marks doesn't count, but for what is put into it."""
    deep, n, inside = 0, len(s), False
    while i < n:
        c = s[i]
        if c == '"':
            inside = not inside
        elif inside and c == "\\":
            i += 1
        elif not inside:
            deep += (c == a) - (c == b)
            if deep == 0:
                return i
        elif c == "\n":
            inside = False
        i += 1
    return -1


def pieces(s):
    out, deep, now = [], 0, ""
    for i, c in enumerate(s):
        deep += (c in "([{<") - (c in ")]}" or c == ">" and s[i - 1] != "-")
        if c == "," and deep == 0:
            out.append(now)
            now = ""
        else:
            now += c
    return out + [now] if now.strip() else out


def main():
    words = sys.argv[1:]
    empty, only, files, protocols = "--empty" in words, [w for w in words if not w.startswith("--")], [], {}
    for folder in ("modules", "lib"):
        for path in sorted(glob.glob(os.path.join(ROOT, folder, "*", "*.swift"))):
            with open(path, encoding="utf-8") as f:
                text = re.sub(r"(?m)^\s*//[^\n]*|(?<=\s)// [^\n]*", "", f.read())
            files.append((os.path.basename(os.path.dirname(path)), os.path.basename(path), text))
            for m in re.finditer(r"\bprotocol (\w+)[^{\n]*\{", text):
                inside = text[m.end():closed(text, m.end() - 1, "{", "}")]
                protocols.setdefault(m[1], set()).update(re.findall(r"(?<=func )[^\s(<]+|\binit\b", inside))
    count = 0
    for module, name, text in files:
        if only and module not in only:
            continue
        owners = [(m.start(), m[1], m[2]) for m in OWNER.finditer(text)]
        for m in GIVES.finditer(text):
            kind, owner = next(((k, o) for at, k, o in reversed(owners) if at <= m.start()), ("", ""))
            a, line = m.end() - 1, text.count("\n", 0, m.start()) + 1
            b = closed(text, a, "(", ")")
            k, end = text.find("{", b), text.find("\n", b)
            if b < 0 or k < 0 or 0 <= end < k or kind == "protocol" or kind == "extension" and m[1].split()[-1] in protocols.get(owner.split(".")[-1], ()):
                continue
            body = text[k + 1:closed(text, k, "{", "}")]
            if "unready(" in body or (body.strip() in ("", "super.init()")) != empty:
                continue
            bad = []
            for p in pieces(text[a + 1:b]):
                own = p.split(":")[0].split()
                if own and not IDLE.search(p) and (own[-1] == "_" or not re.search(r"(?<![\w.])`?" + re.escape(own[-1].strip("`")) + r"`?(?!\w)", body)):
                    bad.append(" ".join(p.split("=")[0].split()))
            if bad:
                count += 1
                print(f"{module}/{name}:{line} {owner}.{m[1].replace('func ', '')}: {'; '.join(bad)}"[:220])
    print(f"{count} functions")


if __name__ == "__main__":
    main()
