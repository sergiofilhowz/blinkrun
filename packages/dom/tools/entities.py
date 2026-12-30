#!/usr/bin/env python3
"""Writes src/html/entities.kova from Python's copy of the standard's named character references."""
import os
from html.entities import html5

names = sorted(html5, key=lambda n: n.encode())


def lit(s):
    return "".join(c if 32 < ord(c) < 127 and c not in '"\\$' else "\\u{%X}" % ord(c) for c in s)


out = ["// The named character references, sorted by name, written by tools/entities.py. A name may end in `;`.", "",
    f"pub const ENTITY_NAMES: [{len(names)}]String = ["]
out += [f'    "{n}",' for n in names] + ["]", "", f"pub const ENTITY_TEXTS: [{len(names)}]String = ["]
out += [f'    "{lit(html5[n])}",' for n in names] + ["]", ""]
open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../src/html/entities.kova"), "w").write("\n".join(out))
